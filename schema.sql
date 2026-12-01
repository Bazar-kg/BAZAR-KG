-- БАЗАР KG: Supabase SQL schema
-- Выполнить целиком в Supabase Dashboard -> SQL Editor -> New query.

create table if not exists public.listings (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  title text not null check (char_length(title) between 4 and 90),
  category text not null check (category in ('Автомобили','Недвижимость','Животные','Техника','Работа','Услуги','Для дома','Другое')),
  price numeric(14,2) check (price is null or price >= 0),
  city text not null check (char_length(city) between 2 and 80),
  phone text not null check (char_length(phone) between 7 and 30),
  image_url text,
  description text check (description is null or char_length(description) <= 1500),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  created_at timestamptz not null default now()
);

create index if not exists listings_status_created_idx
on public.listings(status, created_at desc);
create index if not exists listings_category_city_idx
on public.listings(category, city);

alter table public.listings enable row level security;

-- Посетители видят только одобренные объявления.
drop policy if exists "Public can read approved listings" on public.listings;
create policy "Public can read approved listings"
on public.listings for select
using (status = 'approved');

-- Вошедший пользователь может отправить объявление только от своего имени.
drop policy if exists "Users can submit own pending listings" on public.listings;
create policy "Users can submit own pending listings"
on public.listings for insert to authenticated
with check (auth.uid() = owner_id and status = 'pending');

-- Пользователь может удалить только своё объявление, не менять статус.
drop policy if exists "Users can delete own listings" on public.listings;
create policy "Users can delete own listings"
on public.listings for delete to authenticated
using (auth.uid() = owner_id);

-- Модерация выполняется владельцем проекта через Supabase Dashboard.
-- Не включайте публичную политику UPDATE: иначе пользователь сможет одобрить
-- собственное объявление. Никогда не публикуйте service_role key в браузере.
