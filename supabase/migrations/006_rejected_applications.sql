-- Campus Mall migration 006 : keep rejected applications for 7 days, let sellers fix and resubmit
begin;

-- 1. When a shop was turned down, and why. Only the owner and admins can see a rejected shop's row,
--    so the reason stays private. Sellers cannot write these columns (no grant).
alter table sellers add column rejected_at timestamptz, add column rejection_note text;

-- 2. Rejecting now starts the 7-day clock; approving or reopening clears it.
create or replace function set_seller_status(s uuid, new_status seller_status)
returns void language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.sellers set
    status = new_status,
    rejected_at = case when new_status = 'rejected' then now() else null end,
    rejection_note = case when new_status = 'rejected' then rejection_note else null end
  where id = s;
  if new_status in ('verified', 'rejected') then
    update public.seller_verifications set reviewed_at = now() where seller_id = s;
  end if;
end $$;

-- Admin rejects with a reason the seller will see.
create function reject_seller(s uuid, reason text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  if length(trim(coalesce(reason, ''))) = 0 then raise exception 'Give the seller a reason.'; end if;
  perform public.set_seller_status(s, 'rejected');
  update public.sellers set rejection_note = left(trim(reason), 500) where id = s;
end $$;

-- An admin reopening a record (from 004) must also stop the clock.
create or replace function reopen_verification(s uuid) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.seller_verifications
     set reviewed_at = null, document_deleted_at = null
   where seller_id = s;
  update public.sellers set status = 'pending', rejected_at = null where id = s;
end $$;

-- 3. The seller's side: unlock the application to fix it, then submit it again.
--    Shop details, products and photos are all kept, so nothing has to be typed twice.
create function reopen_my_application() returns void
language plpgsql security definer set search_path = '' as $$
declare sid uuid;
begin
  select id into sid from public.sellers where owner_id = auth.uid() and status = 'rejected';
  if sid is null then raise exception 'You have no rejected application to fix.'; end if;
  update public.seller_verifications
     set reviewed_at = null, document_deleted_at = null
   where seller_id = sid;
end $$;

create function resubmit_application() returns void
language plpgsql security definer set search_path = '' as $$
declare sid uuid;
begin
  select id into sid from public.sellers where owner_id = auth.uid() and status = 'rejected';
  if sid is null then raise exception 'You have no rejected application to resubmit.'; end if;
  if not exists (select 1 from public.seller_verifications
                  where seller_id = sid and document_path is not null and reviewed_at is null) then
    raise exception 'Upload your ID again first, then resubmit.';
  end if;
  update public.sellers set status = 'pending', rejected_at = null where id = sid;
end $$;

revoke execute on function reject_seller(uuid, text), reopen_my_application(),
  resubmit_application() from public, anon;
grant execute on function reject_seller(uuid, text), reopen_my_application(),
  resubmit_application() to authenticated;

-- 4. Applications rejected more than 7 days ago. Only the backend can read this.
--    Self-signed-up shops only: imported shops are never purged.
create view applications_due_for_purge as
select s.id as seller_id,
       v.document_path,
       array(select pi.path from public.product_images pi
              join public.products p on p.id = pi.product_id
             where p.seller_id = s.id) as image_paths
from public.sellers s
left join public.seller_verifications v on v.seller_id = s.id
where s.status = 'rejected' and s.owner_id is not null
  and s.rejected_at < now() - interval '7 days';

revoke all on applications_due_for_purge from anon, authenticated;
grant select on applications_due_for_purge to service_role;

-- Deletes the database rows (shop, products, options, image records, ID record).
-- Files in storage are removed first by purge.mjs. Backend only.
create function purge_application(s uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.sellers
   where id = s and status = 'rejected' and owner_id is not null
     and rejected_at < now() - interval '7 days';
$$;

revoke execute on function purge_application(uuid) from public, anon, authenticated;
grant execute on function purge_application(uuid) to service_role;

commit;
