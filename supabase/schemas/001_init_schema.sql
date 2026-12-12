-- =====================================================================
-- TIKUM : 001_init_schema.sql
-- Tables, triggers, RLS, grants, storage.
-- Run FIRST on a fresh Supabase project. Then run 002_rpc_schema.sql.
-- Sections: 0 ext | 1 static | 2 profiles | 3 events | 4 event_majors
--           5 guests | 6 triggers | 7 RLS | 8 grants | 9 storage
-- Note: bucket inserts and storage.objects policies (section 9) are not
-- tracked by `supabase db diff`. Keep them here, apply via SQL Editor.
-- =====================================================================


-- =====================================================================
-- 0. EXTENSIONS
-- =====================================================================
create extension if not exists pg_trgm with schema extensions;


-- =====================================================================
-- 1. STATIC TABLES (read-only from app, seed via SQL Editor)
-- =====================================================================
create table public.campuses (
  id          smallint generated always as identity primary key,
  name        text not null unique,
  short_name  text,
  city        text,
  latitude    double precision check (latitude  between  -90 and  90),
  longitude   double precision check (longitude between -180 and 180)
);

create table public.majors (
  id    smallint generated always as identity primary key,
  name  text not null unique
);

create table public.categories (
  id    smallint generated always as identity primary key,
  name  text not null unique,
  slug  text not null unique,
  icon  text
);


-- =====================================================================
-- 2. PROFILES
-- faculty = free text (naming differs per campus)
-- =====================================================================
create table public.profiles (
  id              uuid primary key references auth.users(id) on delete cascade,
  full_name       text,
  student_number  text,
  major_id        smallint references public.majors(id),
  faculty         text,
  campus_id       smallint references public.campuses(id),
  avatar_url      text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now(),
  unique (campus_id, student_number)
);

create index profiles_campus_idx on public.profiles (campus_id);
create index profiles_major_idx  on public.profiles (major_id);


-- =====================================================================
-- 3. EVENTS
-- =====================================================================
create table public.events (
  id                     uuid primary key default gen_random_uuid(),
  creator_id             uuid not null references public.profiles(id) on delete cascade,
  host_alias             text,  -- e.g. 'From Wisnu, head of Basket Commun'
  category_id            smallint references public.categories(id),
  campus_id              smallint references public.campuses(id),
  title                  text not null,
  description            text,
  poster_url             text,

  -- forms
  form_url               text,
  requires_form          boolean not null default false,

  -- map viewer
  location_name          text not null,
  location_detail        text,   -- room, floor, building
  latitude               double precision check (latitude  between  -90 and  90),
  longitude              double precision check (longitude between -180 and 180),
  map_place_id           text,   -- optional OSM / Google place id

  -- schedule (stored UTC, shown in Asia/Jakarta)
  start_at               timestamptz not null,
  end_at                 timestamptz not null,
  registration_deadline  timestamptz,
  capacity               integer check (capacity is null or capacity > 0),

  status                 text not null default 'published'
                         check (status in ('published', 'cancelled')),
  created_at             timestamptz not null default now(),
  updated_at             timestamptz not null default now(),

  check (end_at > start_at),
  check ((latitude is null) = (longitude is null)),
  check (not requires_form or form_url is not null)
);

create index events_start_idx      on public.events (start_at);
create index events_category_idx   on public.events (category_id);
create index events_campus_idx     on public.events (campus_id);
create index events_creator_idx    on public.events (creator_id);
create index events_title_trgm_idx on public.events
  using gin (title extensions.gin_trgm_ops);


-- =====================================================================
-- 4. EVENT_MAJORS
-- Target majors of an event. No rows = open to all majors.
-- =====================================================================
create table public.event_majors (
  event_id  uuid     not null references public.events(id)  on delete cascade,
  major_id  smallint not null references public.majors(id)  on delete cascade,
  primary key (event_id, major_id)
);

create index event_majors_major_idx on public.event_majors (major_id);


-- =====================================================================
-- 5. GUESTS
-- form_completed = guest consent: all provided forms filled
-- message        = optional note from guest to host
-- =====================================================================
create table public.guests (
  id              uuid primary key default gen_random_uuid(),
  event_id        uuid not null references public.events(id)   on delete cascade,
  user_id         uuid not null references public.profiles(id) on delete cascade,
  message         text check (message is null or char_length(message) <= 280),
  form_completed  boolean not null default false,
  joined_at       timestamptz not null default now(),
  unique (event_id, user_id)
);

create index guests_user_idx on public.guests (user_id);


-- =====================================================================
-- 6. TRIGGERS
-- =====================================================================

-- updated_at
create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end $$;

create trigger profiles_updated before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger events_updated before update on public.events
  for each row execute function public.set_updated_at();

-- auto-create profile on signup (copies name + avatar from Google metadata)
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name',
             new.raw_user_meta_data ->> 'name'),
    coalesce(new.raw_user_meta_data ->> 'avatar_url',
             new.raw_user_meta_data ->> 'picture')
  );
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- join rules (race safe: row lock on event)
-- status, ended, deadline, consent, capacity
create or replace function public.check_guest_join()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  ev  public.events%rowtype;
  cnt integer;
begin
  select * into ev
  from public.events
  where id = new.event_id
  for update;                      -- serialize joins per event

  if not found then
    raise exception 'Event not found';
  end if;
  if ev.status <> 'published' then
    raise exception 'Event cancelled';
  end if;
  if now() > ev.end_at then
    raise exception 'Event ended';
  end if;
  if ev.registration_deadline is not null and now() > ev.registration_deadline then
    raise exception 'Registration closed';
  end if;
  if ev.requires_form and not new.form_completed then
    raise exception 'Form consent required';
  end if;
  if ev.capacity is not null then
    select count(*) into cnt from public.guests where event_id = new.event_id;
    if cnt >= ev.capacity then
      raise exception 'Event full';
    end if;
  end if;
  return new;
end $$;

create trigger guests_before_insert
  before insert on public.guests
  for each row execute function public.check_guest_join();


-- =====================================================================
-- 7. ROW LEVEL SECURITY
-- =====================================================================
alter table public.campuses     enable row level security;
alter table public.majors       enable row level security;
alter table public.categories   enable row level security;
alter table public.profiles     enable row level security;
alter table public.events       enable row level security;
alter table public.event_majors enable row level security;
alter table public.guests       enable row level security;

-- static: read only
create policy "campuses read"   on public.campuses   for select to authenticated using (true);
create policy "majors read"     on public.majors     for select to authenticated using (true);
create policy "categories read" on public.categories for select to authenticated using (true);

-- profiles: own row, any guest, any event creator
create policy "profiles select related" on public.profiles
  for select to authenticated using (
    id = auth.uid()
    or exists (select 1 from public.guests g where g.user_id    = profiles.id)
    or exists (select 1 from public.events e where e.creator_id = profiles.id)
  );

create policy "profiles update own" on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- events: all signed-in read, creator writes
create policy "events read" on public.events
  for select to authenticated using (true);

create policy "events insert own" on public.events
  for insert to authenticated with check (creator_id = auth.uid());

create policy "events update own" on public.events
  for update to authenticated
  using (creator_id = auth.uid())
  with check (creator_id = auth.uid());

create policy "events delete own" on public.events
  for delete to authenticated using (creator_id = auth.uid());

-- event_majors: all read, creator writes
create policy "event_majors read" on public.event_majors
  for select to authenticated using (true);

create policy "event_majors insert host" on public.event_majors
  for insert to authenticated with check (
    exists (select 1 from public.events e
            where e.id = event_majors.event_id and e.creator_id = auth.uid())
  );

create policy "event_majors delete host" on public.event_majors
  for delete to authenticated using (
    exists (select 1 from public.events e
            where e.id = event_majors.event_id and e.creator_id = auth.uid())
  );

-- guests: all signed-in read ("X joined"), user manages own row, host can kick
create policy "guests select all" on public.guests
  for select to authenticated using (true);

create policy "guests insert own" on public.guests
  for insert to authenticated with check (user_id = auth.uid());

create policy "guests update own" on public.guests
  for update to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

create policy "guests delete own or host" on public.guests
  for delete to authenticated using (
    user_id = auth.uid()
    or exists (select 1 from public.events e
               where e.id = guests.event_id and e.creator_id = auth.uid())
  );


-- =====================================================================
-- 8. GRANTS (least privilege, hides profiles.student_number)
-- =====================================================================
revoke all on public.campuses, public.majors, public.categories,
              public.profiles, public.events, public.event_majors,
              public.guests
  from anon, authenticated;

-- static: select only
grant select on public.campuses, public.majors, public.categories to authenticated;

-- profiles: student_number NOT selectable. Use my_profile() / event_guest_list().
grant select (id, full_name, major_id, faculty, campus_id, avatar_url,
              created_at, updated_at)
  on public.profiles to authenticated;
grant update (full_name, student_number, major_id, faculty, campus_id, avatar_url)
  on public.profiles to authenticated;

-- events: full CRUD, row limits by RLS
grant select, insert, update, delete on public.events to authenticated;

-- event_majors: no update (delete + insert instead)
grant select, insert, delete on public.event_majors to authenticated;

-- guests: only message + form_completed editable
grant select, insert, delete on public.guests to authenticated;
grant update (message, form_completed) on public.guests to authenticated;


-- =====================================================================
-- 9. STORAGE
-- Path rule: {user_id}/{filename}
--   avatars : {user_id}/avatar.jpg
--   posters : {user_id}/{event_id}.jpg
-- =====================================================================
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('posters', 'posters', true, 5242880, array['image/jpeg','image/png','image/webp']),
  ('avatars', 'avatars', true, 2097152, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

-- posters
create policy "posters read" on storage.objects
  for select using (bucket_id = 'posters');

create policy "posters insert own folder" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'posters' and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "posters update own folder" on storage.objects
  for update to authenticated
  using (bucket_id = 'posters' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "posters delete own folder" on storage.objects
  for delete to authenticated using (
    bucket_id = 'posters' and (storage.foldername(name))[1] = auth.uid()::text
  );

-- avatars
create policy "avatars read" on storage.objects
  for select using (bucket_id = 'avatars');

create policy "avatars insert own folder" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "avatars update own folder" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars delete own folder" on storage.objects
  for delete to authenticated using (
    bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text
  );

-- =====================================================================
-- END. Next: 002_rpc_schema.sql, then seed campuses, majors, categories.
-- =====================================================================