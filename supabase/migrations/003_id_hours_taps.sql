-- Campus Mall migration 003 : ID last 4, review date, opening hours, order taps
begin;

-- ---------- opening hours on sellers ----------
-- jsonb example: {"mon": "06:00-24:00", "fri": "06:00-18:00", "sat": "closed"}
alter table sellers add column opening_hours jsonb;
grant insert (opening_hours), update (opening_hours) on sellers to authenticated;

-- ---------- seller ID verification ----------
alter table seller_verifications
  add column id_last4 text check (id_last4 ~ '^[0-9A-Za-z]{4}$'),
  add column reviewed_at timestamptz,
  add column document_deleted_at timestamptz;

-- the file is deleted after review, so the path must be allowed to be empty
alter table seller_verifications alter column document_path drop not null;

grant insert (id_last4), update (id_last4) on seller_verifications to authenticated;

-- when an admin verifies or rejects a seller, the review time starts the 7 day clock
create or replace function set_seller_status(s uuid, new_status seller_status)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.sellers set status = new_status where id = s;
  if new_status in ('verified', 'rejected') then
    update public.seller_verifications set reviewed_at = now() where seller_id = s;
  end if;
end $$;

-- documents that are due for deletion (7 days after review); only the backend can read this
create view id_documents_due as
  select seller_id, document_path
  from seller_verifications
  where reviewed_at < now() - interval '7 days'
    and document_path is not null
    and document_deleted_at is null;

revoke all on id_documents_due from anon, authenticated;
grant select on id_documents_due to service_role;

-- ---------- order taps ----------
create table order_taps (
  id uuid primary key default gen_random_uuid(),
  buyer_id uuid references profiles on delete set null,
  seller_id uuid not null references sellers on delete cascade,
  product_id uuid references products on delete set null,
  option_label text,
  created_at timestamptz not null default now()
);
create index on order_taps (seller_id);
create index on order_taps (buyer_id);

alter table order_taps enable row level security;
revoke all on order_taps from anon, authenticated;
grant select on order_taps to authenticated;
grant insert (buyer_id, seller_id, product_id, option_label) on order_taps to authenticated;
grant all on order_taps to service_role;

create policy tap on order_taps for insert to authenticated
  with check (buyer_id = auth.uid());
create policy read on order_taps for select to authenticated
  using (buyer_id = auth.uid() or owns_seller(seller_id) or is_admin());

commit;