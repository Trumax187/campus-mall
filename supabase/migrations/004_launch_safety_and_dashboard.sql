-- Campus Mall migration 004 (merged): launch safety + admin dashboard

begin;

-- =====================================================================
-- A. LAUNCH SAFETY
-- =====================================================================

-- A1. An approved shop that changes its NAME or WHATSAPP number goes back to 'pending'.
--     Only fires for the shop's own owner; admin edits and the migration script are unaffected.
create function recheck_seller() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.status = 'verified' and auth.uid() = old.owner_id and not public.is_admin()
     and (new.name is distinct from old.name or new.whatsapp is distinct from old.whatsapp) then
    new.status := 'pending';
  end if;
  return new;
end $$;

create trigger recheck_seller before update on sellers
for each row execute function recheck_seller();

-- A2. A seller's ID record must point at a file in their OWN folder,
--     and cannot be changed once an admin has reviewed it.
drop policy create_own on seller_verifications;
drop policy edit_own on seller_verifications;

create policy create_own on seller_verifications for insert
  with check (owns_seller(seller_id)
              and split_part(document_path, '/', 1) = auth.uid()::text);

create policy edit_own on seller_verifications for update
  using (owns_seller(seller_id) and reviewed_at is null)
  with check (owns_seller(seller_id)
              and split_part(document_path, '/', 1) = auth.uid()::text);

-- A3. Admins can delete ID photos once a decision has been made.
create policy seller_ids_admin_delete on storage.objects for delete to authenticated
  using (bucket_id = 'seller-ids' and public.is_admin());

-- The admin page removes the file through the Storage API, then calls this
-- to record it. It only works on records that have already been reviewed.
create function mark_id_deleted(s uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.seller_verifications
     set document_path = null, document_deleted_at = now()
   where seller_id = s and reviewed_at is not null;
end $$;

-- A4. Lets an admin reopen a record (for example after a rejection) so the seller can
--     upload again. Clearing document_deleted_at makes sure the new file is cleaned up later.
create function reopen_verification(s uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.seller_verifications
     set reviewed_at = null, document_deleted_at = null
   where seller_id = s;
  update public.sellers set status = 'pending' where id = s;
end $$;

-- =====================================================================
-- B. ADMIN DASHBOARD DATA
-- =====================================================================

-- B1. Visits: one row per browser per day. No names, numbers or IP addresses.
create table visits (
  day date not null default (now() at time zone 'Africa/Lusaka')::date,
  visitor_id uuid not null,             -- random id made by the visitor's browser
  primary key (day, visitor_id)
);
alter table visits enable row level security;   -- no policies: no direct access
revoke all on visits from anon, authenticated;
grant all on visits to service_role;

create function log_visit(v uuid) returns void
language sql security definer set search_path = '' as $$
  insert into public.visits (visitor_id) values (v) on conflict do nothing;
$$;

-- B2. Order taps. Buyers do not log in, so taps are recorded only through log_tap().
--     This replaces the logged-in-buyer rule from 003 and the direct insert idea from the first 004 draft.
drop policy tap on order_taps;
revoke insert on order_taps from authenticated;

alter table order_taps alter column seller_id drop not null;
alter table order_taps
  add column shop_slug text check (length(shop_slug) <= 60),
  add column product_name text check (length(product_name) <= 120);

create function log_tap(shop text, product text, opt text default null, pid uuid default null)
returns void language plpgsql security definer set search_path = '' as $$
declare sid uuid;
begin
  if shop !~ '^[a-z0-9-]{1,60}$' then return; end if;
  select id into sid from public.sellers
   where slug = shop and status in ('verified', 'imported');
  insert into public.order_taps (seller_id, product_id, option_label, shop_slug, product_name)
  values (sid,
          (select id from public.products where id = pid and seller_id = sid),
          left(opt, 80), shop, left(product, 120));
end $$;

-- B3. Feedback box.
create table feedback (
  id uuid primary key default gen_random_uuid(),
  mood smallint not null check (mood between 1 and 3),      -- 1 bad, 2 okay, 3 good
  message text not null check (length(trim(message)) between 1 and 1000),
  contact text check (length(contact) <= 60),               -- optional
  is_done boolean not null default false,
  created_at timestamptz not null default now()
);
alter table feedback enable row level security;
revoke all on feedback from anon, authenticated;
grant insert (mood, message, contact) on feedback to anon, authenticated;
grant select on feedback to authenticated;
grant update (is_done) on feedback to authenticated;
grant all on feedback to service_role;

create policy send on feedback for insert to anon, authenticated with check (true);
create policy admin_read on feedback for select to authenticated using (is_admin());
create policy admin_update on feedback for update to authenticated
  using (is_admin()) with check (is_admin());

-- B4. Every number on the dashboard, for super admins only.
--     Imported shops count as live, so the dashboard matches what visitors see.
create function admin_stats() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare today date := (now() at time zone 'Africa/Lusaka')::date;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  return jsonb_build_object(
    'visitors_today', (select count(*) from public.visits where day = today),
    'visitors_7',     (select count(distinct visitor_id) from public.visits where day > today - 7),
    'visitors_all',   (select count(distinct visitor_id) from public.visits),
    'taps_today',     (select count(*) from public.order_taps
                       where (created_at at time zone 'Africa/Lusaka')::date = today),
    'taps_7',         (select count(*) from public.order_taps
                       where (created_at at time zone 'Africa/Lusaka')::date > today - 7),
    'taps_all',       (select count(*) from public.order_taps),
    'accounts',       (select count(*) from public.profiles),
    'shops_live',     (select count(*) from public.sellers where status in ('verified', 'imported')),
    'shops_pending',  (select count(*) from public.sellers where status = 'pending'),
    'shops_rejected', (select count(*) from public.sellers where status = 'rejected'),
    'products_live',  (select count(*) from public.products p
                       join public.sellers s on s.id = p.seller_id
                       where s.status in ('verified', 'imported')
                         and p.in_stock and not p.is_sold and not p.is_hidden),
    'days', (select jsonb_agg(jsonb_build_object(
                'day', d::date,
                'visitors', (select count(*) from public.visits v where v.day = d::date),
                'taps', (select count(*) from public.order_taps o
                         where (o.created_at at time zone 'Africa/Lusaka')::date = d::date))
              order by d)
             from generate_series((today - 13)::timestamp, today::timestamp, interval '1 day') d),
    'top_shops', (select coalesce(jsonb_agg(t), '[]') from (
                    select coalesce(s.name, o.shop_slug, 'Unknown') as shop, count(*) as taps
                    from public.order_taps o left join public.sellers s on s.id = o.seller_id
                    where o.created_at > now() - interval '30 days'
                    group by 1 order by 2 desc, 1 limit 5) t)
  );
end $$;

-- =====================================================================
-- C. WHO MAY CALL WHAT
-- =====================================================================
-- Visitors (not logged in) may only log a visit and a tap.
revoke execute on function log_visit(uuid), log_tap(text, text, text, uuid) from public;
grant execute on function log_visit(uuid), log_tap(text, text, text, uuid) to anon, authenticated;

-- Admin-only functions: logged-in users only (each also checks is_admin() inside).
revoke execute on function admin_stats(), mark_id_deleted(uuid), reopen_verification(uuid),
  set_seller_status(uuid, seller_status), set_product_hidden(uuid, boolean) from public, anon;
grant execute on function admin_stats(), mark_id_deleted(uuid), reopen_verification(uuid),
  set_seller_status(uuid, seller_status), set_product_hidden(uuid, boolean) to authenticated;

commit;
