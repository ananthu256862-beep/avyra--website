-- ============================================================
-- AVYRA SUPABASE DATABASE & STORAGE MIGRATION
-- Safe to run multiple times (idempotent)
-- ============================================================

-- 1. Helper trigger for updated_at
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- ============================================================
-- 2. AVYRA PROFILES
-- ============================================================
create table if not exists public.avyra_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  handle text not null,
  name text not null default '',
  email text,
  profile_type text not null default 'personal' check (profile_type in ('personal', 'company', 'both')),
  sector text default '',
  headline text default '',
  bio text default '',
  skills jsonb not null default '[]'::jsonb,
  is_public boolean not null default true,
  avatar_url text,
  avatar_path text,
  state_json jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.avyra_profiles add column if not exists email text;
alter table public.avyra_profiles add column if not exists avatar_path text;
alter table public.avyra_profiles add column if not exists created_at timestamptz not null default now();
alter table public.avyra_profiles add column if not exists updated_at timestamptz not null default now();

create unique index if not exists avyra_profiles_handle_lower_idx
  on public.avyra_profiles (lower(handle));

drop trigger if exists trg_avyra_profiles_updated_at on public.avyra_profiles;
create trigger trg_avyra_profiles_updated_at
  before update on public.avyra_profiles
  for each row execute function public.set_updated_at();

alter table public.avyra_profiles enable row level security;

drop policy if exists "Profiles public read or owner" on public.avyra_profiles;
create policy "Profiles public read or owner"
  on public.avyra_profiles for select
  using (is_public = true or auth.uid() = user_id);

drop policy if exists "Profiles owner insert" on public.avyra_profiles;
create policy "Profiles owner insert"
  on public.avyra_profiles for insert
  with check (auth.uid() = user_id);

drop policy if exists "Profiles owner update" on public.avyra_profiles;
create policy "Profiles owner update"
  on public.avyra_profiles for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Profiles owner delete" on public.avyra_profiles;
create policy "Profiles owner delete"
  on public.avyra_profiles for delete
  using (auth.uid() = user_id);

-- ============================================================
-- 3. AVYRA POSTS (Work Showcase)
-- ============================================================
create table if not exists public.avyra_posts (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  author_name text not null default '',
  author_handle text not null default '',
  author_headline text not null default '',
  title text not null,
  description text not null default '',
  files jsonb not null default '[]'::jsonb,
  likes_count integer not null default 0,
  is_public boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.avyra_posts add column if not exists author_name text not null default '';
alter table public.avyra_posts add column if not exists author_handle text not null default '';
alter table public.avyra_posts add column if not exists author_headline text not null default '';
alter table public.avyra_posts add column if not exists likes_count integer not null default 0;
alter table public.avyra_posts add column if not exists created_at timestamptz not null default now();
alter table public.avyra_posts add column if not exists updated_at timestamptz not null default now();

create index if not exists avyra_posts_user_idx on public.avyra_posts (user_id, created_at desc);

drop trigger if exists trg_avyra_posts_updated_at on public.avyra_posts;
create trigger trg_avyra_posts_updated_at
  before update on public.avyra_posts
  for each row execute function public.set_updated_at();

alter table public.avyra_posts enable row level security;

drop policy if exists "Posts public read or owner" on public.avyra_posts;
create policy "Posts public read or owner"
  on public.avyra_posts for select
  using (is_public = true or auth.uid() = user_id);

drop policy if exists "Posts owner insert" on public.avyra_posts;
create policy "Posts owner insert"
  on public.avyra_posts for insert
  with check (auth.uid() = user_id);

drop policy if exists "Posts owner update" on public.avyra_posts;
create policy "Posts owner update"
  on public.avyra_posts for update
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Posts owner delete" on public.avyra_posts;
create policy "Posts owner delete"
  on public.avyra_posts for delete
  using (auth.uid() = user_id);

-- ============================================================
-- 4. AVYRA MESSAGES
-- ============================================================
create table if not exists public.avyra_messages (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  thread_id text not null,
  recipient_label text not null default '',
  body text not null default '',
  attachments jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists avyra_messages_sender_idx on public.avyra_messages (sender_id, created_at asc);

alter table public.avyra_messages enable row level security;

drop policy if exists "Messages owner select" on public.avyra_messages;
create policy "Messages owner select"
  on public.avyra_messages for select
  using (auth.uid() = sender_id);

drop policy if exists "Messages owner insert" on public.avyra_messages;
create policy "Messages owner insert"
  on public.avyra_messages for insert
  with check (auth.uid() = sender_id);

drop policy if exists "Messages owner delete" on public.avyra_messages;
create policy "Messages owner delete"
  on public.avyra_messages for delete
  using (auth.uid() = sender_id);

-- ============================================================
-- 5. AVYRA JOBS (Published Roles Across All Sectors)
-- ============================================================
create table if not exists public.avyra_jobs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  company_handle text not null default '',
  title text not null,
  sector text not null default 'ops',
  location text not null default 'Remote',
  experience text not null default '0-1',
  is_open boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.avyra_jobs enable row level security;

drop policy if exists "Jobs read open or owner" on public.avyra_jobs;
create policy "Jobs read open or owner"
  on public.avyra_jobs for select
  using (is_open = true or auth.uid() = user_id);

drop policy if exists "Jobs owner insert" on public.avyra_jobs;
create policy "Jobs owner insert"
  on public.avyra_jobs for insert
  with check (auth.uid() = user_id);

drop policy if exists "Jobs owner update" on public.avyra_jobs;
create policy "Jobs owner update"
  on public.avyra_jobs for update
  using (auth.uid() = user_id);

drop policy if exists "Jobs owner delete" on public.avyra_jobs;
create policy "Jobs owner delete"
  on public.avyra_jobs for delete
  using (auth.uid() = user_id);

-- ============================================================
-- 6. AVYRA APPRECIATIONS (Peer Kudos)
-- ============================================================
create table if not exists public.avyra_appreciations (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  from_handle text not null default '',
  from_mode text not null default 'personal',
  target_label text not null,
  badge text not null default 'Problem Solving',
  note text not null,
  created_at timestamptz not null default now()
);

alter table public.avyra_appreciations enable row level security;

drop policy if exists "Appreciations authenticated read" on public.avyra_appreciations;
create policy "Appreciations authenticated read"
  on public.avyra_appreciations for select
  to authenticated
  using (true);

drop policy if exists "Appreciations owner insert" on public.avyra_appreciations;
create policy "Appreciations owner insert"
  on public.avyra_appreciations for insert
  with check (auth.uid() = sender_id);

-- ============================================================
-- 7. SECURE HANDLE-TO-EMAIL LOOKUP RPC FOR LOGIN
-- ============================================================
create or replace function public.resolve_login_email(p_identifier text)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  v_clean text;
  v_email text;
begin
  v_clean := lower(trim(coalesce(p_identifier, '')));
  if v_clean = '' then
    return null;
  end if;

  if position('@' in v_clean) > 1 and position('.' in v_clean) > position('@' in v_clean) then
    return v_clean;
  end if;

  if left(v_clean, 1) <> '@' then
    v_clean := '@' || v_clean;
  end if;

  select coalesce(nullif(p.email, ''), u.email) into v_email
  from public.avyra_profiles p
  join auth.users u on u.id = p.user_id
  where lower(p.handle) = v_clean
  limit 1;

  return v_email;
end;
$$;

revoke all on function public.resolve_login_email(text) from public;
grant execute on function public.resolve_login_email(text) to anon, authenticated;

-- ============================================================
-- 8. STORAGE BUCKET ("avyra-works") & POLICIES
-- ============================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avyra-works', 'avyra-works', true, 10485760, null)
on conflict (id) do update
set public = true,
    file_size_limit = 10485760;

drop policy if exists "Public read avyra-works" on storage.objects;
create policy "Public read avyra-works"
  on storage.objects for select
  using (bucket_id = 'avyra-works');

drop policy if exists "Authenticated upload own folder avyra-works" on storage.objects;
create policy "Authenticated upload own folder avyra-works"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'avyra-works'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Authenticated update own folder avyra-works" on storage.objects;
create policy "Authenticated update own folder avyra-works"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'avyra-works'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Authenticated delete own folder avyra-works" on storage.objects;
create policy "Authenticated delete own folder avyra-works"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'avyra-works'
    and (storage.foldername(name))[1] = auth.uid()::text
  );