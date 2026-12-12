-- =====================================================================
-- TIKUM : 002_rpc_schema.sql
-- Functions callable via supabase.rpc(). Run AFTER 001_init_schema.sql.
-- Sections: 1 helpers | 2 profile | 3 guest list | 4 events feed
--           5 execute grants
-- =====================================================================


-- =====================================================================
-- 1. HELPERS
-- =====================================================================

-- great-circle distance in km (haversine). Null if any input null.
create or replace function public.haversine_km(
  lat1 double precision, lng1 double precision,
  lat2 double precision, lng2 double precision
)
returns double precision
language sql
immutable
parallel safe
set search_path = ''
as $$
  select case
    when lat1 is null or lng1 is null or lat2 is null or lng2 is null then null
    else 12742 * asin(sqrt(least(1,
           power(sin(radians(lat2 - lat1) / 2), 2)
           + cos(radians(lat1)) * cos(radians(lat2))
             * power(sin(radians(lng2 - lng1) / 2), 2)
         )))
  end;
$$;


-- =====================================================================
-- 2. OWN PROFILE (includes student_number)
-- =====================================================================
create or replace function public.my_profile()
returns public.profiles
language sql
stable
security definer
set search_path = public
as $$
  select * from public.profiles where id = auth.uid();
$$;


-- =====================================================================
-- 3. HOST-ONLY GUEST LIST (includes student_number)
-- Returns zero rows if caller is not the event creator.
-- =====================================================================
create or replace function public.event_guest_list(p_event_id uuid)
returns table (
  user_id         uuid,
  full_name       text,
  student_number  text,
  faculty         text,
  message         text,
  form_completed  boolean,
  joined_at       timestamptz
)
language sql
stable
security definer
set search_path = public
as $$
  select p.id, p.full_name, p.student_number, p.faculty,
         g.message, g.form_completed, g.joined_at
  from public.guests g
  join public.profiles p on p.id = g.user_id
  where g.event_id = p_event_id
    and exists (select 1 from public.events e
                where e.id = p_event_id and e.creator_id = auth.uid())
  order by g.joined_at;
$$;


-- =====================================================================
-- 4. EVENTS FEED
-- One query for Calendar, Map, Explore. Runs as caller (RLS applies).
--
-- Filters (null or empty = no filter):
--   p_search        title / host_alias, case-insensitive
--   p_category_ids  any of
--   p_campus_ids    any of
--   p_major_ids     events targeting any of them, OR open-to-all events
--   p_from, p_to    time overlap: end_at >= p_from and start_at < p_to
--   p_only_mapped   true = only events with coordinates (Map)
-- Sort (p_sort): 'distance' (default) | 'time' | 'guests'
--   'distance' needs p_user_lat/lng, else falls back to time.
-- Only published events. Cancelled events are excluded.
-- =====================================================================
create or replace function public.events_feed(
  p_search        text               default null,
  p_category_ids  smallint[]         default null,
  p_campus_ids    smallint[]         default null,
  p_major_ids     smallint[]         default null,
  p_from          timestamptz        default null,
  p_to            timestamptz        default null,
  p_only_mapped   boolean            default false,
  p_user_lat      double precision   default null,
  p_user_lng      double precision   default null,
  p_sort          text               default 'distance',
  p_limit         integer            default 50,
  p_offset        integer            default 0
)
returns table (
  id              uuid,
  creator_id      uuid,
  host_alias      text,
  category_id     smallint,
  campus_id       smallint,
  title           text,
  poster_url      text,
  location_name   text,
  latitude        double precision,
  longitude       double precision,
  start_at        timestamptz,
  end_at          timestamptz,
  capacity        integer,
  guest_count     integer,
  distance_km     double precision,
  is_joined       boolean
)
language sql
stable
set search_path = public
as $$
  with base as (
    select
      e.id, e.creator_id, e.host_alias, e.category_id, e.campus_id,
      e.title, e.poster_url, e.location_name, e.latitude, e.longitude,
      e.start_at, e.end_at, e.capacity,
      (select count(*) from public.guests g where g.event_id = e.id)::integer
        as guest_count,
      public.haversine_km(p_user_lat, p_user_lng, e.latitude, e.longitude)
        as distance_km,
      exists (select 1 from public.guests g
              where g.event_id = e.id and g.user_id = auth.uid())
        as is_joined
    from public.events e
    where e.status = 'published'
      and (coalesce(p_search, '') = ''
           or e.title      ilike '%' || p_search || '%'
           or e.host_alias ilike '%' || p_search || '%')
      and (coalesce(cardinality(p_category_ids), 0) = 0
           or e.category_id = any (p_category_ids))
      and (coalesce(cardinality(p_campus_ids), 0) = 0
           or e.campus_id = any (p_campus_ids))
      and (coalesce(cardinality(p_major_ids), 0) = 0
           or not exists (select 1 from public.event_majors em
                          where em.event_id = e.id)
           or exists (select 1 from public.event_majors em
                      where em.event_id = e.id
                        and em.major_id = any (p_major_ids)))
      and (p_from is null or e.end_at   >= p_from)
      and (p_to   is null or e.start_at <  p_to)
      and (not p_only_mapped or e.latitude is not null)
  )
  select b.id, b.creator_id, b.host_alias, b.category_id, b.campus_id,
         b.title, b.poster_url, b.location_name, b.latitude, b.longitude,
         b.start_at, b.end_at, b.capacity, b.guest_count, b.distance_km,
         b.is_joined
  from base b
  order by
    case when p_sort = 'distance' then b.distance_km end asc nulls last,
    case when p_sort = 'guests'   then b.guest_count end desc,
    b.start_at asc,
    b.id
  limit  greatest(coalesce(p_limit, 50), 1)
  offset greatest(coalesce(p_offset, 0), 0);
$$;


-- =====================================================================
-- 5. EXECUTE GRANTS (signed-in users only)
-- =====================================================================
revoke execute on function public.haversine_km(double precision, double precision, double precision, double precision) from public, anon;
revoke execute on function public.my_profile()            from public, anon;
revoke execute on function public.event_guest_list(uuid)  from public, anon;
revoke execute on function public.events_feed(text, smallint[], smallint[], smallint[], timestamptz, timestamptz, boolean, double precision, double precision, text, integer, integer) from public, anon;

grant execute on function public.haversine_km(double precision, double precision, double precision, double precision) to authenticated;
grant execute on function public.my_profile()            to authenticated;
grant execute on function public.event_guest_list(uuid)  to authenticated;
grant execute on function public.events_feed(text, smallint[], smallint[], smallint[], timestamptz, timestamptz, boolean, double precision, double precision, text, integer, integer) to authenticated;