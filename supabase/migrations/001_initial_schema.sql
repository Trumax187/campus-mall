-- Campus Mall: initial schema (draft, check against the agreed spec)
-- Run once on an empty Supabase project.
begin;

create type user_role as enum ('user', 'super_admin');
create type seller_status as enum ('pending', 'verified', 'rejected', 'imported');

-- ---------- tables ----------
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  role user_role not null default 'user',
  full_name text,
  phone text,
  created_at timestamptz not null default now()
);

create table sellers (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid unique references profiles on delete set null, -- null = migrated, unclaimed
  slug text not null unique,
  name text not null,
  area text not null check (area in ('Hostels','Main campus','Ridgeway','Off-campus','Online')),
  location text,
  about text,
  whatsapp text check (whatsapp ~ '^260[0-9]{9}$'),
  free_delivery boolean not null default false,
  accepts_cash boolean not null default true,
  accepts_mobile_money boolean not null default false,
  logo_path text,
  status seller_status not null default 'pending',
  created_at timestamptz not null default now()
);

create table seller_verifications (
  seller_id uuid primary key references sellers on delete cascade,
  id_type text not null check (id_type in ('student_id','other_id')),
  document_path text not null,
  submitted_at timestamptz not null default now()
);

create table categories (
  id text primary key,
  name text not null
);

create table products (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references sellers on delete cascade,
  category_id text not null references categories,
  name text not null,
  description text,
  condition text check (condition in ('New','Used','Pre-owned')),
  details text[] not null default '{}',
  compare_group text,
  is_sold boolean not null default false,
  in_stock boolean not null default true,
  is_hidden boolean not null default false, -- admin moderation
  created_at timestamptz not null default now()
);
create index on products (seller_id);
create index on products (category_id);

create table product_options (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references products on delete cascade,
  label text not null,
  price numeric(10,2) check (price > 0), -- null = ask for price
  position int not null default 0
);
create index on product_options (product_id);

create table product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references products on delete cascade,
  path text not null,
  position int not null default 0
);
create index on product_images (product_id);

-- ---------- functions ----------
create function is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.profiles
                 where id = auth.uid() and role = 'super_admin');
$$;

create function owns_seller(s uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.sellers
                 where id = s and owner_id = auth.uid());
$$;

create function owns_product(p uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.products pr
                 join public.sellers s on s.id = pr.seller_id
                 where pr.id = p and s.owner_id = auth.uid());
$$;

create function handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, new.raw_user_meta_data ->> 'full_name');
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
for each row execute function handle_new_user();

create function set_seller_status(s uuid, new_status seller_status) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.sellers set status = new_status where id = s;
end $$;

create function set_product_hidden(p uuid, hidden boolean) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not public.is_admin() then raise exception 'not allowed'; end if;
  update public.products set is_hidden = hidden where id = p;
end $$;

-- ---------- privileges (column level protects role, status, is_hidden) ----------
revoke all on profiles, sellers, seller_verifications, categories,
  products, product_options, product_images from anon, authenticated;

grant select on sellers, categories, products, product_options, product_images
  to anon, authenticated;
grant select on profiles, seller_verifications to authenticated;

grant update (full_name, phone) on profiles to authenticated;

grant insert (owner_id, slug, name, area, location, about, whatsapp, free_delivery,
  accepts_cash, accepts_mobile_money, logo_path) on sellers to authenticated;
grant update (name, area, location, about, whatsapp, free_delivery,
  accepts_cash, accepts_mobile_money, logo_path) on sellers to authenticated;
grant delete on sellers to authenticated;

grant insert (seller_id, id_type, document_path),
      update (id_type, document_path) on seller_verifications to authenticated;

grant insert (seller_id, category_id, name, description, condition, details,
  compare_group, is_sold, in_stock) on products to authenticated;
grant update (category_id, name, description, condition, details,
  compare_group, is_sold, in_stock) on products to authenticated;
grant delete on products to authenticated;

grant insert, update, delete on product_options, product_images to authenticated;

-- ---------- row level security ----------
alter table profiles enable row level security;
alter table sellers enable row level security;
alter table seller_verifications enable row level security;
alter table categories enable row level security;
alter table products enable row level security;
alter table product_options enable row level security;
alter table product_images enable row level security;

create policy read on profiles for select using (id = auth.uid() or is_admin());
create policy edit on profiles for update using (id = auth.uid());

create policy read on sellers for select
  using (status in ('verified','imported') or owner_id = auth.uid() or is_admin());
create policy create_own on sellers for insert with check (owner_id = auth.uid());
create policy edit_own on sellers for update using (owner_id = auth.uid());
create policy admin_delete on sellers for delete using (is_admin());

create policy read on seller_verifications for select
  using (owns_seller(seller_id) or is_admin());
create policy create_own on seller_verifications for insert
  with check (owns_seller(seller_id));
create policy edit_own on seller_verifications for update
  using (owns_seller(seller_id));

create policy read on categories for select using (true);

create policy read on products for select using (
  owns_seller(seller_id) or is_admin()
  or (not is_hidden and exists (select 1 from sellers s
      where s.id = seller_id and s.status in ('verified','imported'))));
create policy create_own on products for insert with check (owns_seller(seller_id));
create policy edit_own on products for update using (owns_seller(seller_id));
create policy remove on products for delete using (owns_seller(seller_id) or is_admin());

create policy read on product_options for select
  using (exists (select 1 from products p where p.id = product_id));
create policy write_own on product_options for all
  using (owns_product(product_id)) with check (owns_product(product_id));

create policy read on product_images for select
  using (exists (select 1 from products p where p.id = product_id));
create policy write_own on product_images for all
  using (owns_product(product_id)) with check (owns_product(product_id));

-- ---------- storage: files go in a folder named after the user's id ----------
insert into storage.buckets (id, name, public) values
  ('listing-images', 'listing-images', true),
  ('seller-ids', 'seller-ids', false);

create policy listing_images_own on storage.objects for all to authenticated
  using (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'listing-images' and (storage.foldername(name))[1] = auth.uid()::text);

create policy seller_ids_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'seller-ids' and (storage.foldername(name))[1] = auth.uid()::text);

create policy seller_ids_read on storage.objects for select to authenticated
  using (bucket_id = 'seller-ids'
    and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- ---------- categories ----------
insert into categories (id, name) values
  ('food','Food'), ('fashion','Fashion'), ('beauty','Beauty and hair'),
  ('phones','Phones'), ('tech','Electronics'), ('books','Books and stationery'),
  ('services','Services and printing'), ('loans','Loans');

commit;
