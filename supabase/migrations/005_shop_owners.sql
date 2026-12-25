-- Campus Mall migration 005 (reviewed, v2): give imported shops to their owners.
-- Additions: audit log, undo with restore (unassign_shop), profile safety net.
begin;

--  Who assigned which shop to whom, and when. Admin-only.
--    "snapshot" keeps the shop's details exactly as they were when it was handed over,
--    so a wrong owner's edits can be rolled back.
create table shop_assignments (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references sellers on delete cascade,
  owner_id uuid references profiles on delete set null,
  assigned_by uuid references profiles on delete set null,
  assigned_at timestamptz not null default now(),
  unassigned_at timestamptz,
  snapshot jsonb not null
);
-- a shop can have only one open assignment at a time
create unique index on shop_assignments (seller_id) where unassigned_at is null;

alter table shop_assignments enable row level security;
revoke all on shop_assignments from anon, authenticated;
grant select on shop_assignments to authenticated;
grant all on shop_assignments to service_role;
create policy admin_read on shop_assignments for select to authenticated using (is_admin());

--  A super admin links an imported shop to the seller's account, using the seller's sign-up email.
create function assign_shop(s uuid, owner_email text) returns void
language plpgsql security definer set search_path = '' as $$
declare u uuid;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  select id into u from auth.users
   where lower(email) = lower(trim(owner_email)) and email_confirmed_at is not null;
  if u is null then raise exception 'No confirmed account uses that email. Ask the seller to sign up and confirm first.'; end if;
  if exists (select 1 from public.sellers where owner_id = u) then raise exception 'That account already has a shop.'; end if;

  -- make sure the account has a profile row, otherwise the link below would fail
  insert into public.profiles (id) values (u) on conflict do nothing;

  update public.sellers set owner_id = u where id = s and owner_id is null;
  if not found then raise exception 'That shop already has an owner.'; end if;

  -- record who did this, and the shop exactly as it is right now
  insert into public.shop_assignments (seller_id, owner_id, assigned_by, snapshot)
  select s, u, auth.uid(), jsonb_build_object(
           'name', name, 'area', area, 'location', location, 'about', about,
           'whatsapp', whatsapp, 'free_delivery', free_delivery,
           'accepts_cash', accepts_cash, 'accepts_mobile_money', accepts_mobile_money,
           'logo_path', logo_path, 'opening_hours', opening_hours)
    from public.sellers where id = s;
end $$;

--  The undo. Takes the shop back from the account it was assigned to and puts back
--     its name, number and other details as they were. It refuses while that person's
--     ID photo is still in storage: delete the photo first, then run this.
create function unassign_shop(s uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare snap jsonb; doc text;
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;

  select snapshot into snap from public.shop_assignments
   where seller_id = s and unassigned_at is null;
  if snap is null then raise exception 'That shop was not assigned through assign_shop.'; end if;

  -- the ID photo must be gone from storage before its record is cleared
  select document_path into doc from public.seller_verifications where seller_id = s;
  if doc is not null and exists (
       select 1 from storage.objects where bucket_id = 'seller-ids' and name = doc) then
    raise exception 'Delete this person''s ID photo first, then undo again.';
  end if;
  delete from public.seller_verifications where seller_id = s;

  -- restore the shop exactly as it was when it was handed over
  update public.sellers set
    owner_id = null,
    status = 'imported',
    name = snap ->> 'name',
    area = snap ->> 'area',
    location = snap ->> 'location',
    about = snap ->> 'about',
    whatsapp = snap ->> 'whatsapp',
    free_delivery = (snap ->> 'free_delivery')::boolean,
    accepts_cash = (snap ->> 'accepts_cash')::boolean,
    accepts_mobile_money = (snap ->> 'accepts_mobile_money')::boolean,
    logo_path = snap ->> 'logo_path',
    opening_hours = nullif(snap -> 'opening_hours', 'null'::jsonb)
  where id = s;

  update public.shop_assignments set unassigned_at = now()
   where seller_id = s and unassigned_at is null;
end $$;

revoke execute on function assign_shop(uuid, text), unassign_shop(uuid) from public, anon;
grant execute on function assign_shop(uuid, text), unassign_shop(uuid) to authenticated;

-- The name/number check from 004 now covers imported shops too.
--    Without this, the new owner of an imported shop could swap its number and stay live.
create or replace function recheck_seller() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if old.status in ('verified', 'imported') and auth.uid() = old.owner_id and not public.is_admin()
     and (new.name is distinct from old.name or new.whatsapp is distinct from old.whatsapp) then
    new.status := 'pending';
  end if;
  return new;
end $$;

commit;