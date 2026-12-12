# Tikum — Project Specification

> Audience: AI coding agent (Opencode). Read fully before any task.
> Source of truth for product, data, and conventions. If code and this file disagree, ask the user.
> Precedence: this file > skill files > agent defaults.

## 1. Overview

- **Name:** Tikum — Campus Life
- **Meaning:** from "Titik kumpul": a point where people meet and do activities.
- **Tagline:** Discover events and activities on campus. From campus people for campus people.
- **Context:** university assignment, subject "Mobile Development". Keep scope realistic.
- **Product:** mobile app where any campus member can publish events and any other member can join.
- **Personality:** fun, attractive, friendly, cheerful.
- **Primary color:** orange (suggested seed `#F97316`). Define once in the theme file. Never hardcode colors in widgets.
- **Font:** Plus Jakarta Sans.
- **App language:** Indonesian (`id_ID`). All user-facing strings in Indonesian. Code, comments, identifiers, commit messages in English.
- **Theme:** light only. No dark mode.
- **Timezone:** `Asia/Jakarta`. DB stores UTC (`timestamptz`). Convert on display and on input.
- **Platform:** Android first. Do not add iOS-only code. Do not break iOS build.
- **Cost rule:** free tier and free software only (Supabase free, OpenStreetMap, free packages).

## 2. Tech stack

| Concern       | Choice                                                                                                             |
| ------------- | ------------------------------------------------------------------------------------------------------------------ |
| Framework     | Flutter (stable), Dart null-safe                                                                                   |
| UI library    | `forui`                                                                                                            |
| Icons         | Lucide, via `FIcons` bundled with forui. Do not add another icon package                                           |
| Backend       | Supabase (Auth, Postgres, Storage). Free tier                                                                      |
| State         | `flutter_riverpod` (Notifier / AsyncNotifier). No codegen                                                          |
| Routing       | `go_router` with auth redirect                                                                                     |
| Map           | `flutter_map` + `latlong2`, OpenStreetMap tiles. Set `userAgentPackageName`                                        |
| Login         | `google_sign_in` → Supabase `signInWithIdToken`. Google only                                                       |
| Location      | `geolocator`                                                                                                       |
| External apps | `url_launcher` (directions, form links), `add_2_calendar` (add to calendar)                                        |
| Images        | `image_picker` (resize on pick), `cached_network_image`                                                            |
| Datetime      | `intl` (`id_ID`), `timeago` (`id`), `timezone` (`Asia/Jakarta`)                                                    |
| Models        | Hand-written immutable classes with `fromJson` / `toJson`. No freezed, no json_serializable                        |
| Config        | `--dart-define-from-file=env.json` (gitignored). Keys: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID` |

Rules:

- Add a package only if needed. Check it exists on pub.dev before adding. Never invent package names.
- Never put the Supabase `service_role` key in the app.
- Out of scope: push notifications, chat, comments, favorites, dark mode, check-in, QR.

## 3. Agent skills

Installed in the project. Load the matching skill before the related work.

| Skill                            | Source                | Use for                           |
| -------------------------------- | --------------------- | --------------------------------- |
| forui-setup                      | arasan01/forui-skills | install, app bootstrap            |
| forui-theming                    | arasan01/forui-skills | orange theme                      |
| forui-styling                    | arasan01/forui-skills | style overrides                   |
| forui-layout-navigation          | arasan01/forui-skills | scaffold, bottom bar, tabs        |
| forui-content-components         | arasan01/forui-skills | cards, badges, avatars, tiles     |
| forui-controls                   | arasan01/forui-skills | buttons, checkbox, switch         |
| forui-forms-inputs               | arasan01/forui-skills | profile form, event form, pickers |
| forui-overlays-feedback          | arasan01/forui-skills | dialogs, sheets, toasts, popovers |
| forui-hooks-icons-localization   | arasan01/forui-skills | hooks, `FIcons`, `id` locale      |
| forui-best-practices             | arasan01/forui-skills | general forui rules               |
| forui-cli                        | arasan01/forui-skills | forui CLI usage                   |
| forui-widget-previews            | arasan01/forui-skills | widget previews                   |
| supabase                         | supabase/agent-skills | auth, client, storage             |
| supabase-postgres-best-practices | supabase/agent-skills | SQL, RLS, indexes                 |

Suggested extras (optional, install if available; verify source first):

- A general Flutter skill covering Riverpod + go_router + testing. Example: `flutter` from `alinaqi/maggy`. It assumes Freezed. **This spec overrides it: no codegen.**
- `flutter_agent_skills` (dev package, `dart run flutter_agent_skills init`). Detects stack from `pubspec.yaml`. Writes `.claude/skills`, readable by Opencode. Optional.

Opencode reads skills from `.opencode/skills/`, `.claude/skills/`, or `.agents/skills/`.

## 4. Project layout

```
tikum/
├── AGENTS.md                  # short pointer, rules summary
├── docs/SPEC.md               # this file
├── env.json                   # gitignored, dart-define values
├── supabase/schemas/
│   ├── 001_init_schema.sql        # tables, triggers, RLS, grants, storage
│   └── 002_rpc_schema.sql         # functions (RPC)
└── lib/
    ├── main.dart
    ├── app/                   # app.dart, router.dart
    ├── core/
    │   ├── config/            # env, constants
    │   ├── theme/             # orange forui theme
    │   ├── supabase/          # client provider
    │   ├── utils/             # datetime (Jakarta), distance, url helpers
    │   └── widgets/           # shared widgets
    └── features/
        ├── auth/              # splash, login, onboarding gate
        ├── static_data/       # campuses, majors, categories (cached)
        ├── events/            # model, repository, detail, form, event card
        ├── guests/            # model, repository, guest card
        ├── calendar/
        ├── map/
        ├── explore/
        └── profile/
```

Per feature: `data/` (repository), `domain/` (models), `providers/`, `presentation/` (screens, widgets).
Screens are thin. Supabase calls only inside repositories. Repositories exposed via Riverpod providers.

## 5. Database

Source: `supabase/schemas/001_init_schema.sql` then `002_rpc_schema.sql`. If schema changes, create new files on same level and update this section. Schemas are forward-only and not executable. Schemas will be executed by user on Supabase web interfase.

### 5.1 Tables

| Table                 | Key columns                                                                                                                                                                                                                                                           |
| --------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `campuses` (static)   | id, name, short_name, city, latitude, longitude                                                                                                                                                                                                                       |
| `majors` (static)     | id, name                                                                                                                                                                                                                                                              |
| `categories` (static) | id, name, slug, icon                                                                                                                                                                                                                                                  |
| `profiles`            | id (= auth user), full_name, student_number, major_id, faculty (free text), campus_id, avatar_url                                                                                                                                                                     |
| `events`              | id, creator_id, host_alias, category_id, campus_id, title, description, poster_url, form_url, requires_form, location_name, location_detail, latitude, longitude, map_place_id, start_at, end_at, registration_deadline, capacity, status (`published` / `cancelled`) |
| `event_majors`        | event_id, major_id. No rows = open to all majors                                                                                                                                                                                                                      |
| `guests`              | id, event_id, user_id, message (≤ 280), form_completed, joined_at. Unique (event_id, user_id)                                                                                                                                                                         |

Static tables are read-only from the app. Never write them. Seed via SQL Editor.
Profile is auto-created on signup from Google metadata (name, avatar).
`faculty` stays free text. Do not make it a dropdown.
`events.host_alias` is a display label, e.g. "From Wisnu, head of Basket Commun". Any profile may create events.

### 5.2 Access rules (RLS + grants)

- Signed-in users only. `anon` has no access.
- `profiles.student_number` is **not selectable** by direct query. Never `select('*')` on `profiles`. List columns explicitly.
  - Own full profile: `rpc('my_profile')`.
  - Host guest list with student numbers: `rpc('event_guest_list', {p_event_id})`.
- `profiles` rows readable if: own, or user is a guest somewhere, or user created an event.
- `events`: all signed-in read. Only creator inserts, updates, deletes.
- `guests`: all signed-in read. User inserts and deletes own row. Host may delete any guest row of own event (kick). User updates only own `message`, `form_completed`.
- `profiles` update: own row, columns `full_name, student_number, major_id, faculty, campus_id, avatar_url`.
- `.update().select()` on `profiles` fails (returning hidden column). Update, then call `my_profile()`.
- Join trigger rejects: cancelled, ended, registration closed, full, consent missing when `requires_form`. Map DB error messages to Indonesian toasts:
  - `Event cancelled`, `Event ended`, `Registration closed`, `Event full`, `Form consent required`, `Event not found`.

### 5.3 RPC

| Function                       | Purpose                                                |
| ------------------------------ | ------------------------------------------------------ |
| `my_profile()`                 | Own profile incl. `student_number`                     |
| `event_guest_list(p_event_id)` | Host-only guest list incl. `student_number`, `message` |
| `events_feed(...)`             | Feed for Calendar, Map, Explore                        |
| `haversine_km(...)`            | Helper, used by feed                                   |

`events_feed` params: `p_search, p_category_ids, p_campus_ids, p_major_ids, p_from, p_to, p_only_mapped, p_user_lat, p_user_lng, p_sort ('distance'|'time'|'guests'), p_limit, p_offset`.
Returns: `id, creator_id, host_alias, category_id, campus_id, title, poster_url, location_name, latitude, longitude, start_at, end_at, capacity, guest_count, distance_km, is_joined`.

- Excludes cancelled events.
- Time filter is overlap: `end_at >= p_from and start_at < p_to`.
- Major filter includes open-to-all events.
- `p_sort='distance'` without user location falls back to time.
- Resolve category/campus names client-side from cached static data.

### 5.4 Direct queries (no RPC)

```dart
// event detail
supabase.from('events').select('*, guests(count), event_majors(major_id)').eq('id', id).single();

// guests of an event (Guest card)
supabase.from('guests')
  .select('user_id, message, joined_at, profiles(full_name, avatar_url)')
  .eq('event_id', id).order('joined_at');

// profile tabs
// as guest: guests where user_id = me → events(...)
// as host : events where creator_id = me (include cancelled)
```

### 5.5 Storage

| Bucket    | Path                       | Limit |
| --------- | -------------------------- | ----- |
| `avatars` | `{user_id}/avatar.jpg`     | 2 MB  |
| `posters` | `{user_id}/{event_id}.jpg` | 5 MB  |

Public read. Write only inside own `{user_id}/` folder. Use upsert. Save public URL with cache-bust query (`?v=<millis>`) into `avatar_url` / `poster_url`. Resize on pick (poster max width 1280, avatar 512).

## 6. App flow and auth

1. **Splash:** brand icon for ~2 s. Meanwhile restore Supabase session and load static data.
2. No session → **Login**. Session → continue.
3. **Onboarding gate:** if `full_name` or `campus_id` is empty → force Profile Form. Cannot reach shell until filled.
4. **Shell** with bottom Navigation Bar and Header.
5. Router redirects by auth state. Sign-out returns to Login.

## 7. Screens

### 7.1 Splash

Brand icon, short display.

### 7.2 Login

One button: "Masuk dengan Google". Supabase Google auth via `signInWithIdToken`. Show error toast on failure.

### 7.3 Header (component)

- Left: campus selector. Default from `profiles.campus_id`. Selection scopes the filter of Calendar, Map, Explore. Changing it does not change the profile.
- Right: user avatar. Tap → Profile screen.

### 7.4 Navigation Bar (component)

Calendar, Map, Explore, Profile. Lucide icons via `FIcons`.

### 7.5 Calendar

Events per day.

- Horizontal day strip from today, endless forward scroll. Each cell: day name + number. Selected day highlighted.
- Selecting a day → `events_feed` with `p_from` = day start, `p_to` = next day start (Jakarta time).
- Filters: categories, campuses, majors (multi-select).
- Sort: nearest distance (default), time, number of guests.
- List uses Event `card-default`.
- Empty state: friendly Indonesian text.

### 7.6 Map

Interactive OSM map of events with coordinates (`p_only_mapped = true`).

- Filters: categories, campuses, majors, date span chips: Hari ini, Minggu ini, Bulan ini, Bulan depan.
- Marker shows poster thumbnail and title.
- Collision: events with identical coordinates (round to 5 decimals) stack into one marker. Label: "Top event and N more" (Indonesian: "{title} dan {N} lainnya"). Top = most guests, tie → earliest start.
- Tap single marker → Event Detail. Tap stack → bottom sheet listing events as `card-default`.
- Show user location dot if permission granted. Initial center: user location, else selected campus coordinates.

### 7.7 Explore

Search and flexible filter. Includes past events (no default `p_from`).

- Search bar (debounced, title + host alias).
- Filters: categories, campuses, majors, date range picker.
- Paginated list (`p_limit`, `p_offset`) using `card-default`.

### 7.8 Profile

- Shows all own profile data (via `my_profile()`), resolved names for major and campus.
- Ellipsis menu: "Ubah profil" → Profile Form; "Keluar" → logout.
- Tabs: "Sebagai tamu" and "Sebagai penyelenggara". Both list `card-default`.
  - Host tab: "Buat acara" button → Event Form (create).
  - Cancelled events show a "Dibatalkan" badge.

### 7.9 Event Detail

- Shows all event data: poster, title, host alias, category, campus, target majors (or "Semua jurusan"), description, schedule, registration deadline, location name + detail, form link (opens via `url_launcher`).
- Ellipsis menu (host only): Edit, Delete (confirm dialog).
- Join / Leave button. State from guest row of current user. Hidden or disabled with reason when cancelled, ended, closed, or full.
- Occupant badge from guests vs capacity (only if capacity set):
  - full: guests ≥ capacity
  - almost full: guests ≥ 80% of capacity
  - otherwise normal "{n}/{capacity}" or "{n} bergabung".
- "Tambah ke kalender": opens external Calendar app on event creation page (`add_2_calendar`).
- Distance from user + embedded map preview (single marker).
- "Petunjuk arah": opens external map app in directions mode (geo / Google Maps / OSM URL via `url_launcher`).
- Guest list using Guest `card-default`.
- Host only: kick guest (confirm dialog, delete guest row). Host may open guest details via `event_guest_list` (student number, faculty, form status).
- **Join dialog:** optional message field (≤ 280). If `requires_form`: show form link and a required checkbox "Saya sudah mengisi semua formulir". Checked → `form_completed = true`. Unchecked → cannot confirm.
- **Leave dialog:** simple confirm.

### 7.10 Profile Form

- Avatar picker with its own "Simpan foto" action. Separate from data save.
- Fields: full name, student number, campus (dropdown), major (dropdown), faculty (free text).
- Data saves with its own "Simpan" button.
- Student number unique per campus. Map unique violation to a friendly error.

### 7.11 Event Form (create + edit)

- Poster picker with its own upload action. Separate from data save. Poster upload enabled only after the event row exists (after first data save). Client may generate the event UUID up front.
- Fields: title, description, host alias, category, campus, target majors (multi-select, optional), location name, location detail, map pin picker (tap map → lat/lng; both or none), start, end, registration deadline (optional), capacity (optional), form URL, requires-form switch.
- Validation mirrors DB: `end > start`, `requires_form` needs `form_url`, capacity > 0, lat/lng together.
- Edit mode: also a "Batalkan acara" switch (sets `status = 'cancelled'`).
- Target majors saved by replacing `event_majors` rows (delete then insert).

## 8. Components

### Event `card-default`

Poster, title, humanized datetime ("Besok, 14.00"), number of guests, distance (hide if unknown), host alias.

### Guest `card-default`

`profile.avatar_url` (fallback: initials), `profile.full_name`, `message`, `joined_at` (humanized).

## 9. Conventions

**Dart / Flutter**

- Run `dart format`, keep `flutter analyze` clean. A task is not done until analyze is clean and relevant tests pass.
- Files `snake_case.dart`. Classes `PascalCase`. Providers suffixed `Provider`.
- Prefer `const`. No business logic in `build`.
- Use forui widgets (`F*`) and `FIcons`. Use Material widgets only if forui has no equivalent.
- Use theme tokens for color, spacing, typography. No magic colors.
- Handle loading, empty, error states on every async screen. Use `AsyncValue`.
- Errors: catch `PostgrestException`, `AuthException`, `StorageException` in repositories. Surface Indonesian messages via toast.
- No `print`. Use `debugPrint` guarded by `kDebugMode`.

**Localization**

- UI strings in Indonesian. Keep them centralized (e.g. `core/strings.dart`) or via forui localization. No scattered literals in logic.
- Dates: `intl` with `id_ID`, zone `Asia/Jakarta`. Example: "Sen, 8 Des 2026 · 14.00 WIB".

**Data**

- Send UTC ISO strings to DB. Convert to Jakarta for display and pickers.
- Select explicit columns. Paginate lists.
- Distance: device GPS; fallback to selected campus coordinates; else hide.
- Never trust client for authorization. RLS is the boundary.

**Git**

- Small commits. Conventional prefix (`feat:`, `fix:`, `chore:`, `docs:`).
- Never commit `env.json`, keystores, or keys.

## 10. Infra setup (one-time, manual)

1. Create Supabase project (free tier).
2. SQL Editor: run `001_init_schema.sql`, then `002_rpc_schema.sql`.
3. Seed `campuses`, `majors`, `categories`.
4. Google Cloud: create OAuth clients (Web + Android with SHA-1). Enable Google provider in Supabase Auth with the Web client ID/secret.
5. Create `env.json` with the three keys. Run with `flutter run --dart-define-from-file=env.json`.
6. Verify buckets `avatars`, `posters` exist and are public.

## 11. Assumptions (confirm with user if wrong)

- "Nearest range" sort in Calendar means nearest **distance**.
- Majors filter matches events targeting that major, plus events open to all.
- "Almost full" threshold is 80% of capacity.
- No page to view other users' profiles.
- Host may also join own event (not blocked).
- Cancelled events are hidden from feeds, visible in host profile tab and by direct link.
- Android first; iOS config deferred.

