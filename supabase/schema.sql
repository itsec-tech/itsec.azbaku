-- ============================================================================
-- ITSecurity.az — Supabase schema
-- Run this once in: Supabase Dashboard → SQL Editor → New query → paste → Run
-- Reverse-engineered from src/types/types.ts and src/services/api.ts
-- ============================================================================

create extension if not exists "pgcrypto";

-- ─── profiles ────────────────────────────────────────────────────────────
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  phone text,
  role text not null default 'customer' check (role in ('customer','dealer','distributor','admin')),
  dealer_status text not null default 'none' check (dealer_status in ('none','pending','approved','rejected')),
  credit_limit numeric not null default 0,
  credit_used numeric not null default 0,
  address text,
  city text,
  country text not null default 'Azerbaijan',
  avatar_url text,
  language text not null default 'az' check (language in ('en','az','ru')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Auto-create a profile row whenever a new auth user signs up
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.profiles (id, email, full_name)
  values (new.id, new.email, new.raw_user_meta_data->>'full_name')
  on conflict (id) do nothing;
  return new;
end;
$$ language plpgsql security definer set search_path = public;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ─── categories ──────────────────────────────────────────────────────────
create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  name_az text,
  name_ru text,
  slug text not null unique,
  description text,
  image_url text,
  parent_id uuid references public.categories(id) on delete set null,
  sort_order int not null default 0,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- ─── brands ──────────────────────────────────────────────────────────────
create table if not exists public.brands (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  logo_url text,
  description text,
  website_url text,
  is_active boolean not null default true,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- ─── products ────────────────────────────────────────────────────────────
create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  name_az text,
  name_ru text,
  slug text not null unique,
  sku text,
  description text,
  description_az text,
  description_ru text,
  category_id uuid references public.categories(id) on delete set null,
  brand_id uuid references public.brands(id) on delete set null,
  price numeric not null default 0,
  dealer_price numeric,
  distributor_price numeric,
  cost_price numeric,
  stock_qty int not null default 0,
  is_active boolean not null default true,
  is_featured boolean not null default false,
  thumbnail_url text,
  specifications jsonb not null default '{}'::jsonb,
  tags text[],
  weight_kg numeric,
  warranty_months int not null default 12,
  model_number text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists products_category_idx on public.products(category_id);
create index if not exists products_brand_idx on public.products(brand_id);

-- ─── product_images ──────────────────────────────────────────────────────
create table if not exists public.product_images (
  id uuid primary key default gen_random_uuid(),
  product_id uuid not null references public.products(id) on delete cascade,
  url text not null,
  alt_text text,
  sort_order int not null default 0,
  is_primary boolean not null default false
);
create index if not exists product_images_product_idx on public.product_images(product_id);

-- ─── banners ─────────────────────────────────────────────────────────────
create table if not exists public.banners (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  subtitle text,
  image_url text not null,
  link_url text,
  button_text text,
  is_active boolean not null default true,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

-- ─── blog_posts ──────────────────────────────────────────────────────────
create table if not exists public.blog_posts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  title_az text,
  title_ru text,
  slug text not null unique,
  content text,
  excerpt text,
  thumbnail_url text,
  author_id uuid references public.profiles(id) on delete set null,
  is_published boolean not null default false,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ─── cart_items ──────────────────────────────────────────────────────────
create table if not exists public.cart_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  quantity int not null default 1,
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);

-- ─── wishlist_items ──────────────────────────────────────────────────────
create table if not exists public.wishlist_items (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);

-- ─── orders ──────────────────────────────────────────────────────────────
create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  order_number text not null unique,
  user_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending','confirmed','processing','shipped','delivered','cancelled','refunded')),
  is_dealer_order boolean not null default false,
  subtotal numeric not null default 0,
  discount_amount numeric not null default 0,
  tax_amount numeric not null default 0,
  total numeric not null default 0,
  shipping_name text,
  shipping_phone text,
  shipping_address text,
  shipping_city text,
  shipping_country text not null default 'Azerbaijan',
  notes text,
  invoice_url text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Auto-generate order_number (e.g. ORD-000001) when left blank
create sequence if not exists public.order_number_seq;
create or replace function public.set_order_number()
returns trigger as $$
begin
  if new.order_number is null or new.order_number = '' then
    new.order_number := 'ORD-' || lpad(nextval('public.order_number_seq')::text, 6, '0');
  end if;
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_set_order_number on public.orders;
create trigger trg_set_order_number
  before insert on public.orders
  for each row execute function public.set_order_number();

-- ─── order_items ─────────────────────────────────────────────────────────
create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  product_sku text,
  quantity int not null default 1,
  unit_price numeric not null default 0,
  total_price numeric not null default 0
);
create index if not exists order_items_order_idx on public.order_items(order_id);

-- ─── quote_requests ──────────────────────────────────────────────────────
create table if not exists public.quote_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending',
  message text not null,
  quoted_amount numeric,
  admin_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- ─── messages ────────────────────────────────────────────────────────────
create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  admin_id uuid references public.profiles(id) on delete set null,
  subject text not null,
  content text not null,
  is_from_admin boolean not null default false,
  is_read boolean not null default false,
  parent_id uuid references public.messages(id) on delete set null,
  created_at timestamptz not null default now()
);

-- ─── site_settings ───────────────────────────────────────────────────────
create table if not exists public.site_settings (
  key text primary key,
  value text,
  description text,
  updated_at timestamptz not null default now()
);

-- ============================================================================
-- Row Level Security
-- ============================================================================
alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.brands enable row level security;
alter table public.products enable row level security;
alter table public.product_images enable row level security;
alter table public.banners enable row level security;
alter table public.blog_posts enable row level security;
alter table public.cart_items enable row level security;
alter table public.wishlist_items enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.quote_requests enable row level security;
alter table public.messages enable row level security;
alter table public.site_settings enable row level security;

-- helper: is the current user an admin?
create or replace function public.is_admin()
returns boolean as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$ language sql security definer stable;

-- profiles
create policy "profiles: self read" on public.profiles for select using (auth.uid() = id or public.is_admin());
create policy "profiles: self update" on public.profiles for update using (auth.uid() = id or public.is_admin());
create policy "profiles: admin insert" on public.profiles for insert with check (auth.uid() = id or public.is_admin());

-- public catalog data — anyone can read active rows, only admins can write
create policy "categories: public read" on public.categories for select using (is_active or public.is_admin());
create policy "categories: admin write" on public.categories for all using (public.is_admin()) with check (public.is_admin());

create policy "brands: public read" on public.brands for select using (is_active or public.is_admin());
create policy "brands: admin write" on public.brands for all using (public.is_admin()) with check (public.is_admin());

create policy "products: public read" on public.products for select using (is_active or public.is_admin());
create policy "products: admin write" on public.products for all using (public.is_admin()) with check (public.is_admin());

create policy "product_images: public read" on public.product_images for select using (true);
create policy "product_images: admin write" on public.product_images for all using (public.is_admin()) with check (public.is_admin());

create policy "banners: public read" on public.banners for select using (is_active or public.is_admin());
create policy "banners: admin write" on public.banners for all using (public.is_admin()) with check (public.is_admin());

create policy "blog_posts: public read" on public.blog_posts for select using (is_published or public.is_admin());
create policy "blog_posts: admin write" on public.blog_posts for all using (public.is_admin()) with check (public.is_admin());

create policy "site_settings: public read" on public.site_settings for select using (true);
create policy "site_settings: admin write" on public.site_settings for all using (public.is_admin()) with check (public.is_admin());

-- cart / wishlist — user manages their own rows
create policy "cart: own rows" on public.cart_items for all using (auth.uid() = user_id or public.is_admin()) with check (auth.uid() = user_id);
create policy "wishlist: own rows" on public.wishlist_items for all using (auth.uid() = user_id or public.is_admin()) with check (auth.uid() = user_id);

-- orders — user sees/creates their own, admin sees/updates all
create policy "orders: own read" on public.orders for select using (auth.uid() = user_id or public.is_admin());
create policy "orders: own insert" on public.orders for insert with check (auth.uid() = user_id);
create policy "orders: admin update" on public.orders for update using (public.is_admin());

create policy "order_items: read via order" on public.order_items for select using (
  exists (select 1 from public.orders o where o.id = order_id and (o.user_id = auth.uid() or public.is_admin()))
);
create policy "order_items: insert via order" on public.order_items for insert with check (
  exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);

-- quote requests
create policy "quotes: own read" on public.quote_requests for select using (auth.uid() = user_id or public.is_admin());
create policy "quotes: own insert" on public.quote_requests for insert with check (auth.uid() = user_id);
create policy "quotes: admin update" on public.quote_requests for update using (public.is_admin());

-- messages — user sees own thread, admin sees all
create policy "messages: own read" on public.messages for select using (auth.uid() = user_id or public.is_admin());
create policy "messages: own insert" on public.messages for insert with check (auth.uid() = user_id or public.is_admin());

-- ============================================================================
-- Seed data (safe to re-run — uses ON CONFLICT DO NOTHING)
-- ============================================================================
insert into public.brands (name, slug, is_active, sort_order) values
  ('Hikvision', 'hikvision', true, 1)
on conflict (slug) do nothing;

insert into public.categories (name, name_az, slug, sort_order) values
  ('IP Cameras', 'IP Kameralar', 'ip-cameras', 1),
  ('Analog Cameras', 'Analog Kameralar', 'analog-cameras', 2),
  ('DVR / NVR', 'DVR / NVR', 'dvr-nvr', 3),
  ('PoE Switches', 'PoE Açarlar', 'switches', 4),
  ('Cables & Accessories', 'Kabel & Aksesuarlar', 'cables-accessories', 5),
  ('Access Control', 'Giriş Nəzarəti', 'access-control', 6),
  ('Alarms', 'Həyəcan Sistemləri', 'alarms', 7),
  ('PTZ Cameras', 'PTZ Kameralar', 'ptz-cameras', 8)
on conflict (slug) do nothing;

-- ============================================================================
-- After running this file:
-- 1. Sign up a user through the app (/auth).
-- 2. In Supabase → Table Editor → profiles, set that user's `role` to 'admin'.
-- 3. You can now log in and manage products/banners/blog from /admin.
-- ============================================================================
