-- =====================================================================
-- מיגרציה v4: מפעילים, רשימות קבועות, והרשאות
-- להריץ פעם אחת: Supabase Dashboard -> SQL Editor -> New query -> Run
-- =====================================================================

-- 0. תיקון הרשאות (השגיאה "permission denied" מהבדיקה הקודמת)
grant usage on schema public to authenticated;
grant select, insert, update on public.delivery_notes to authenticated;
grant select, insert on storage.objects to authenticated;

-- 1. פרטי המפעיל (ממולאים אוטומטית בחלק ג׳)
create table if not exists public.operator_profiles (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null,
  id_or_phone text,
  role        text,
  updated_at  timestamptz not null default now()
);

alter table public.operator_profiles enable row level security;

drop policy if exists "own profile read" on public.operator_profiles;
create policy "own profile read" on public.operator_profiles
  for select to authenticated using (user_id = auth.uid());

drop policy if exists "own profile insert" on public.operator_profiles;
create policy "own profile insert" on public.operator_profiles
  for insert to authenticated with check (user_id = auth.uid());

drop policy if exists "own profile update" on public.operator_profiles;
create policy "own profile update" on public.operator_profiles
  for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());

grant select, insert, update on public.operator_profiles to authenticated;

-- 2. רשימות קבועות משותפות (נהגים, חברות נהג, רכבים, מזמיני עבודה)
create table if not exists public.lookups (
  id         uuid primary key default gen_random_uuid(),
  kind       text not null check (kind in ('driver','company','vehicle','performed_for')),
  value      text not null,
  created_at timestamptz not null default now(),
  unique (kind, value)
);

alter table public.lookups enable row level security;

drop policy if exists "read lookups" on public.lookups;
create policy "read lookups" on public.lookups
  for select to authenticated using (true);

drop policy if exists "add lookups" on public.lookups;
create policy "add lookups" on public.lookups
  for insert to authenticated with check (true);

drop policy if exists "remove lookups" on public.lookups;
create policy "remove lookups" on public.lookups
  for delete to authenticated using (true);

grant select, insert, delete on public.lookups to authenticated;

-- 3. הוספת סוג חומר "שפכי תעשייה" נעשית באפליקציה (רשימה מקומית לכל מכשיר)
