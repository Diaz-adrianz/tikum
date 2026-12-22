# Tikum Implementation Tasks

> Implements `docs/SPEC.md`. Read `AGENTS.md` and `docs/SPEC.md` fully before starting a task.
> Each task is self-contained. Work top to bottom unless a task says otherwise.

**Goal:** Build the Tikum campus-event app described by `docs/SPEC.md`, using Flutter, Forui, Riverpod, go_router, and Supabase.

**Architecture:** Feature-first Flutter app. Thin screens read Riverpod providers; repositories own every Supabase call. Supabase RLS is the authorization boundary. Models are hand-written immutable classes. No code generation.

**Tech Stack:** Flutter stable, Forui, `flutter_riverpod`, `go_router`, `supabase_flutter`, `google_sign_in`, `flutter_map` + `latlong2`, `geolocator`, `url_launcher`, `add_2_calendar`, `image_picker`, `cached_network_image`, `intl`, `timeago`, `timezone`.

**Spec:** `docs/SPEC.md`

## Global Constraints

- UI text in Indonesian. Code, comments identifiers, and commits in English.
- Light theme only. Orange brand. No hardcoded colors outside `lib/core/theme/`.
- Timezone `Asia/Jakarta`. Database stores UTC. Convert on input and display.
- Use `flutter_riverpod`. No codegen. No freezed. No json_serializable.
- Use `go_router`. Auth redirect owns navigation.
- Use Forui `F*` widgets and `FIcons`. Do not add another icon package.
- Supabase calls only inside repositories. Screens never call `Supabase.instance`.
- Never `select('*')` on `profiles`. Explicit columns only.
- `profiles.student_number`: use `rpc('my_profile')` or `rpc('event_guest_list')`.
- Static tables (`campuses`, `majors`, `categories`) are read-only from the app.
- Never use the `service_role` key. Never commit `env.json` or keys.
- Add packages only after verifying them on pub.dev. Do not invent package names.
- Free tier and free tools only.
- Schema changes: edit `supabase/schemas/*.sql` and update `docs/SPEC.md` section 5.
- Every async screen handles loading, empty, and error states.
- Errors surface as Indonesian toasts. Repositories wrap Postgrest, Auth, and Storage failures in `AppException`.

## Execution Rules

- No commit step in any task.
- No automated tests in this plan; testing is paused by request.
- Load the matching Forui skill before UI work and the Supabase skill before repository/data work.
- A task is done when the listed files exist, `dart format lib` is applied, and `flutter analyze` is clean.
- Do not add a new dependency when an installed dependency or the Flutter SDK already covers the need.

## Review Focus

These are the failure modes most likely to escape normal review:

1. **Timezone drift** — Jakarta input must become UTC for Supabase; UTC from Supabase must display in Jakarta. Check Task 3, 16, 20, 22.
2. **Hidden profile columns** — any query or update on `profiles` that returns `student_number` will fail. Check Task 6, 13, 19.
3. **Join denial reasons** — cancelled, ended, registration closed, full, and missing form consent must each produce the right Indonesian message and the right disabled button. Check Task 3, 20.
4. **Missing origin** — device location denied, selected campus without coordinates, or event without coordinates must hide distance and fall back safely. Check Task 11, 15, 17, 20.
5. **Map collisions** — coordinates rounded to five decimals; stack selection uses most guests, then earliest start. Check Task 17.

---

## Outline

### Phase A — Foundation

1. Packages, environment, font, platform permissions
2. Light orange theme and Plus Jakarta Sans
3. Strings, Jakarta datetime, distance, error mapping, toasts
4. Supabase client provider and storage repository
5. Google auth repository and auth providers
6. Profile model, repository, controller
7. Static data models, repository, campus scope
8. Profile form and avatar upload
9. App root, router, splash, login, onboarding gate

### Phase B — Shell and shared UI

10. App shell: header, campus selector, bottom navigation
11. Device location and search origin
12. Event and guest models, feed query
13. Event and guest repositories
14. Feed, detail, profile-tab providers
15. Shared event card, guest card, async view, filter sheet

### Phase C — Feature screens

16. Calendar screen
17. Map screen
18. Explore screen
19. Profile screen
20. Event detail: display, join/leave, external actions
21. Event detail: host tools and guest management
22. Event form: fields, validation, create/edit
23. Event form: poster upload and map pin picker
24. Final integration and static audit

### Phase D — Release

25. Play Store release preparation

---

## Phase A — Foundation

### Task 1: Packages, environment, font, platform permissions

**Files:**
- Modify: `pubspec.yaml`
- Modify: `.gitignore`
- Modify: `README.md`
- Create: `env.example.json`
- Create: `lib/core/config/env.dart`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `ios/Runner/Info.plist`
- Create: `assets/fonts/PlusJakartaSans/PlusJakartaSans.ttf`

**Depends on:** none

**Interfaces produced:**
- `abstract final class AppEnv` with `static const String supabaseUrl`, `supabasePublishableKey`, `googleWebClientId`, `googleIosClientId`, all read through `String.fromEnvironment`.

- [x] Add dependencies with `flutter pub add flutter_riverpod go_router flutter_map latlong2 geolocator url_launcher add_2_calendar image_picker cached_network_image intl timeago timezone` and `flutter pub add flutter_localizations --sdk=flutter`. Keep every existing dependency; `material_ui` is required by the current Flutter/Forui setup.
- [x] Run `flutter pub get` and fix resolution errors before writing code.
- [x] Verify `supabase/schemas/001_init_schema.sql` and `002_rpc_schema.sql` match SPEC section 5. Do not edit the schema in this task; if it diverges, stop and ask the user.
- [x] Add `env.json` to `.gitignore`.
- [x] Create `lib/core/config/env.dart`:

```dart
abstract final class AppEnv {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabasePublishableKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const googleWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');
}
```

- [x] Create `env.example.json` with exactly these keys: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `GOOGLE_WEB_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`; use empty strings or placeholders.
- [x] Download Plus Jakarta Sans into `assets/fonts/PlusJakartaSans/PlusJakartaSans.ttf` (Google Fonts variable font, OFL). Verify file is non-empty. Update `pubspec.yaml` fonts to family `PlusJakartaSans` with that asset. Remove the Manrope font entry only; leave the Manrope folder in place unless the user asks to delete it.
- [x] Add Android permissions in `android/app/src/main/AndroidManifest.xml`: `android.permission.INTERNET`, `android.permission.ACCESS_COARSE_LOCATION`, `android.permission.ACCESS_FINE_LOCATION`.
- [x] Add Android `<queries>` entries for the `geo` and `https` VIEW intents so `canLaunchUrl` works for directions.
- [x] Add iOS usage descriptions in `ios/Runner/Info.plist`: `NSLocationWhenInUseUsageDescription`, `NSPhotoLibraryUsageDescription`, and `NSCalendarsUsageDescription`, all in Indonesian.
- [x] Update `README.md` with the manual setup from SPEC section 10: create Supabase project, run `001_init_schema.sql`, run `002_rpc_schema.sql`, seed static tables, create Google OAuth clients, create `env.json`, run `flutter run --dart-define-from-file=env.json`.

**Done when:** dependencies resolve, font asset exists, permissions are declared, and `env.json` is ignored.

---

### Task 2: Light orange theme and Plus Jakarta Sans

**Files:**
- Modify: `lib/core/theme/colors.dart`
- Modify: `lib/core/theme/typography.dart`
- Modify: `lib/core/theme/theme.dart`
- Modify: `lib/core/theme/style.dart` if new tokens are needed
- Modify: `lib/main.dart`

**Depends on:** Task 1

**Interfaces produced:**
- `FThemeData get lightTheme`
- `extension FColorsExtensions` with `AppColors get app`
- `AppColors` fields `success` and `warning`

- [x] Keep only `lightColors`. Delete `darkColors` and `darkTheme`. The app is light-only.
- [x] Set light tokens: `primary` `#F97316`, `primaryForeground` `#FFFFFF`, `background` and `card` `#FFFFFF`, `foreground` `#1C1917`, `secondary` and `muted` `#F5F5F4`, `secondaryForeground` `#292524`, `mutedForeground` `#78716C`, `border` `#E7E5E4`, `destructive` and `error` `#DC2626`. Keep the generated token structure.
- [x] Extend `AppColors` with `final Color success` (`#16A34A`) and `final Color warning` (`#F59E0B`). Implement `copyWith`, `lerp`, `==`, and `hashCode` for both fields. Add a `const AppColors({this.success = ..., this.warning = ...})` constructor.
- [x] Point both display and body typefaces at `PlusJakartaSans`. `_typography` must pass the family to `_display` and `_body`.
- [x] Update `main.dart` to use only `lightTheme`: remove `darkTheme` and the brightness switch in `FTheme`.
- [x] Keep `toApproximateMaterialTheme()` only while Material widgets remain; do not add dark Material theme.
- [x] Use `Theme.of`/Forui tokens in widgets. No `Color(0x...)` outside theme files.

**Done when:** `lightTheme` is the only theme, the font is Plus Jakarta Sans, and no widget defines a raw color.

---

### Task 3: Strings, Jakarta datetime, distance, error mapping, toasts

**Files:**
- Create: `lib/core/strings.dart`
- Create: `lib/core/utils/datetime.dart`
- Create: `lib/core/utils/distance.dart`
- Create: `lib/core/utils/errors.dart`
- Create: `lib/core/widgets/toast.dart`

**Depends on:** Tasks 1–2

**Interfaces produced:**

```dart
abstract final class S {
  static const appName = 'Tikum';
  static const tagline = 'Temukan acara dan kegiatan di kampus.';
  static const studentNumberTaken = 'NIM sudah dipakai di kampus ini.';
  static String joinedCount(int n) => '$n bergabung';
  static String occupancy(int n, int capacity) => '$n/$capacity';
  static String moreEvents(String title, int n) => '$title dan $n lainnya';
  // ...all other Indonesian UI strings
}

final Location jakarta;
DateTime parseUtc(Object? value);
TZDateTime toJakarta(DateTime instant);
DateTime toUtc(TZDateTime instant);
DateTime jakartaToday();
({DateTime from, DateTime to}) dayRangeJakarta(DateTime day); // UTC bounds
({DateTime from, DateTime to}) weekRangeJakarta(DateTime day); // UTC bounds, Monday start
({DateTime from, DateTime to}) monthRangeJakarta(DateTime day, {int monthOffset = 0}); // UTC bounds, calendar month
String formatCardDate(DateTime utcStart);
String formatEventSchedule(DateTime utcStart, DateTime utcEnd);
String formatDateOnly(DateTime instant);
String formatTimeOnly(DateTime instant);
String? formatDistanceKm(double? km);

class AppException implements Exception {
  const AppException(this.message);
  final String message;
}

String errorMessage(Object error);
void showToast(BuildContext context, String message, {bool error = false});
```

- [x] Centralize every user-facing string in `S`. Add the exact spec labels: `Masuk dengan Google`, `Semua jurusan`, `Tambah ke kalender`, `Petunjuk arah`, `Dibatalkan`, `Sebagai tamu`, `Sebagai penyelenggara`, `Buat acara`, `Ubah profil`, `Keluar`, `Saya sudah mengisi semua formulir`, `Simpan foto`, `Simpan`, `Hari ini`, `Minggu ini`, `Bulan ini`, `Bulan depan`, `{n} bergabung`, `{n}/{capacity}`, and `{title} dan {N} lainnya` as a helper.
- [x] Add nav labels `Kalender`, `Peta`, `Jelajah`, `Profil`; common actions `Batal`, `Hapus`, `Tutup`, `Coba lagi`; empty/error/loading copy; join/leave/guest/host copy; form field labels and hints.
- [x] Initialize `tz.initializeTimeZones()` in `main` in Task 9. `jakarta` is `tz.getLocation('Asia/Jakarta')`.
- [x] `parseUtc` parses ISO strings and returns a UTC `DateTime`. Never use `DateTime.toLocal()` for display.
- [x] `formatCardDate` returns examples like `Hari ini, 14.00`, `Besok, 14.00`, or `Sen, 8 Des · 14.00` in `id_ID`/Jakarta. `formatEventSchedule` returns `Sen, 8 Des 2026 · 14.00–16.00 WIB`. End time is shown only when useful.
- [x] `formatDistanceKm(double? km)`: null → null; `< 1` → metres rounded (`800 m`); otherwise one decimal with Indonesian comma (`1,2 km`).
- [x] `errorMessage` maps `PostgrestException`, `AuthException`, `StorageException`, socket/network errors, and `AppException`. Map DB join messages exactly: `Event cancelled` → `Acara sudah dibatalkan.`; `Event ended` → `Acara sudah berakhir.`; `Registration closed` → `Pendaftaran sudah ditutup.`; `Event full` → `Acara sudah penuh.`; `Form consent required` → `Kamu harus mengisi formulir terlebih dahulu.`; `Event not found` → `Acara tidak ditemukan.` Unique violation (`23505`) → `NIM sudah dipakai di kampus ini.`
- [x] `showToast` calls `showFToast` with `FToastVariant.primary` or `.destructive`, title text, and 3-second duration. It must be called below `FToaster`.

**Done when:** all date, distance, error, and string helpers exist and no screen will need a literal.

---

### Task 4: Supabase client provider and storage repository

**Files:**
- Create: `lib/core/supabase/supabase_provider.dart`
- Create: `lib/core/supabase/storage_repository.dart`

**Depends on:** Tasks 1, 3

**Interfaces produced:**

```dart
final supabaseProvider = Provider<SupabaseClient>((ref) => Supabase.instance.client);

class StorageRepository {
  StorageRepository(this._client);
  Future<String> uploadAvatar(Uint8List bytes);
  Future<String> uploadPoster({required String eventId, required Uint8List bytes});
}
final storageRepositoryProvider = Provider<StorageRepository>(...);
```

- [x] `supabaseProvider` returns `Supabase.instance.client`; never initialize Supabase inside a widget.
- [x] `uploadAvatar`: current user id required; path `{userId}/avatar.jpg`; upload with `upsert: true`, content type `image/jpeg`; return public URL with `?v=<milliseconds>`.
- [x] `uploadPoster`: current user id required; path `{userId}/{eventId}.jpg`; same options; return cache-busted public URL.
- [x] Wrap storage failures in `AppException(errorMessage(error))`.
- [x] Do not add a second storage bucket or a different path shape.

**Done when:** both uploads match SPEC section 5.5 and no screen touches `storage` directly.

---

### Task 5: Google auth repository and auth providers

**Files:**
- Create: `lib/features/auth/data/auth_repository.dart`
- Create: `lib/features/auth/providers/auth_providers.dart`

**Depends on:** Tasks 1, 3, 4

**Interfaces produced:**

```dart
class AuthRepository {
  AuthRepository(this._client, this._googleSignIn);
  Future<void> signInWithGoogle();
  Future<void> signOut();
}

final authRepositoryProvider = Provider<AuthRepository>(...);
final authStateProvider = StreamProvider<AuthState>(...);
final currentUserProvider = Provider<User?>(...);
final authControllerProvider = AsyncNotifierProvider<AuthController, void>(...);
```

- [x] `AuthRepository` is the only class that calls `GoogleSignIn` and `client.auth`.
- [x] Initialize Google Sign-In exactly once: `GoogleSignIn.instance.initialize(clientId: AppEnv.googleIosClientId.isEmpty ? null : AppEnv.googleIosClientId, serverClientId: AppEnv.googleWebClientId)`. Cache the future in the repository.
- [x] `signInWithGoogle`: `authenticate()`, read `account.authentication.idToken`, throw a clear `AppException` when null or when Google returns a cancellation/failure exception, then `client.auth.signInWithIdToken(provider: OAuthProvider.google, idToken: idToken)`.
- [x] `signOut`: call `GoogleSignIn.instance.signOut()` and `client.auth.signOut()`.
- [x] `authStateProvider` streams `client.auth.onAuthStateChange`. `currentUserProvider` falls back to `client.auth.currentUser` so the first frame is never falsely signed out.
- [x] `AuthController.signIn` and `.signOut` set `AsyncLoading`/`AsyncData` and rethrow `AppException` for the login screen toast.

**Done when:** auth logic compiles without touching `Supabase.instance` outside the repository/provider layer.

---

### Task 6: Profile model, repository, controller

**Files:**
- Create: `lib/features/profile/domain/profile.dart`
- Create: `lib/features/profile/data/profile_repository.dart`
- Create: `lib/features/profile/providers/profile_providers.dart`

**Depends on:** Tasks 3–5

**Interfaces produced:**

```dart
class Profile {
  final String id;
  final String? fullName;
  final String? studentNumber;
  final int? majorId;
  final String? faculty;
  final int? campusId;
  final String? avatarUrl;
  factory Profile.fromJson(Map<String, dynamic> json);
  bool get isComplete; // fullName non-empty and campusId non-null
}

class ProfilePatch {
  final String? fullName;
  final String? studentNumber;
  final int? majorId;
  final String? faculty;
  final int? campusId;
  Map<String, Object?> toJson();
}

class ProfileRepository {
  Future<Profile> fetchMyProfile();
  Future<Profile> updateProfile(ProfilePatch patch);
  Future<Profile> updateAvatar(String avatarUrl);
}

final myProfileProvider = AsyncNotifierProvider<MyProfileController, Profile?>(...);
```

- [x] `fetchMyProfile` calls `client.rpc('my_profile')` and parses the composite response; accept both a JSON object and a single-element list because PostgREST versions differ. Never `select` from `profiles`.
- [x] `updateProfile` runs `profiles.update(patch.toJson()).eq('id', userId)` with **no** `.select()`, then calls `fetchMyProfile()`.
- [x] `updateAvatar` updates only `avatar_url`, then calls `fetchMyProfile()`.
- [x] Map `23505` on `(campus_id, student_number)` to `S.studentNumberTaken`.
- [x] `MyProfileController.build` returns `null` when signed out; otherwise fetches. Expose `refresh()`, `save(ProfilePatch)`, `uploadAvatar(Uint8List)`. After save/upload, update state with the fresh `Profile`.
- [x] Do not fetch profiles of other users in this task.

**Done when:** profile reads and writes avoid hidden columns and the controller exposes every mutation the profile screens need.

---

### Task 7: Static data models, repository, campus scope

**Files:**
- Create: `lib/features/static_data/domain/campus.dart`
- Create: `lib/features/static_data/domain/major.dart`
- Create: `lib/features/static_data/domain/category.dart`
- Create: `lib/features/static_data/domain/static_data.dart`
- Create: `lib/features/static_data/data/static_data_repository.dart`
- Create: `lib/features/static_data/providers/static_data_providers.dart`

**Depends on:** Tasks 3–4

**Interfaces produced:**

```dart
class Campus {
  final int id;
  final String name;
  final String? shortName;
  final String? city;
  final double? latitude;
  final double? longitude;
}
class Major { final int id; final String name; }
class Category { final int id; final String name; final String slug; final String? icon; }

class StaticData {
  final List<Campus> campuses;
  final List<Major> majors;
  final List<Category> categories;
  Campus? campusById(int? id);
  Major? majorById(int? id);
  Category? categoryById(int? id);
}

final staticDataProvider = FutureProvider<StaticData>(...);
final campusScopeProvider = NotifierProvider<CampusScope, int?>(...);
final selectedCampusProvider = Provider<Campus?>(...);
```

- [x] Repository selects explicit columns only: campuses `id, name, short_name, city, latitude, longitude`; majors `id, name`; categories `id, name, slug, icon`. Run the three reads concurrently.
- [x] Never write to these tables.
- [x] `CampusScope` exposes `void select(int? campusId)` and `void ensureInitialized(int? campusId)`. `ensureInitialized` only sets state when state is null.
- [x] `selectedCampusProvider` resolves `campusScopeProvider` against loaded static data and returns null when either is absent.
- [x] Cache the `FutureProvider`; do not refetch static data per screen.

**Done when:** static data loads once, lookups are sync, and the campus scope is ready for the header and filters.

---

### Task 8: Profile form and avatar upload

**Files:**
- Create: `lib/features/profile/presentation/profile_form_screen.dart`

**Depends on:** Tasks 3, 4, 6, 7

**Interfaces produced:**
- `class ProfileFormScreen extends ConsumerStatefulWidget` with `final bool isOnboarding`.
- Route use: onboarding (no back) and `/profile/edit` (back allowed).

- [x] Use `FScaffold` and a nested `FHeader` titled `Lengkapi profil` for onboarding or `Ubah profil` for editing.
- [x] Fields: avatar; `full name` (required); `student number`; `campus` (`FSelect<Campus>`, required by onboarding gate); `major` (`FSelect<Major>`, optional); `faculty` (free text, never a dropdown).
- [x] Prefill from `myProfileProvider.valueOrNull`; keep `TextEditingController`s local and dispose them.
- [x] Avatar section has its own `Simpan foto` action. Pick with `ImagePicker` `maxWidth: 512`, `imageQuality: 85`; upload through `MyProfileController.uploadAvatar`; toast success/failure.
- [x] Data section has its own `Simpan` action. Validate full name; campus is required in both modes, since clearing it would force the onboarding gate again. Call `MyProfileController.save(ProfilePatch(...))`.
- [x] On success: toast; onboarding stays until router sees a complete profile; edit mode pops.
- [x] On unique NIM violation: show `NIM sudah dipakai di kampus ini.` on the student-number field or toast. Never leak the raw Postgres message.
- [x] Handle loading with a disabled button/progress indicator. Disable double submits.

**Done when:** a new user can complete onboarding and an existing user can edit all profile fields and avatar.

---

### Task 9: App root, router, splash, login, onboarding gate

**Files:**
- Create: `lib/app/app.dart`
- Create: `lib/app/router.dart`
- Create: `lib/features/auth/presentation/splash_screen.dart`
- Create: `lib/features/auth/presentation/login_screen.dart`
- Create: `lib/features/auth/presentation/onboarding_screen.dart`
- Replace: `lib/main.dart`

**Depends on:** Tasks 1–8

**Interfaces produced:**

```dart
final splashReadyProvider = FutureProvider<void>(...);

abstract final class AppRoutes {
  static const home = '/';
  static const splash = '/splash';
  static const login = '/login';
  static const onboarding = '/onboarding';
  static const calendar = '/calendar';
  static const map = '/map';
  static const explore = '/explore';
  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const eventNew = '/events/new';
  static const eventDetail = '/events/:id';
  static String eventEdit(String id) => '/events/$id/edit';
  static String event(String id) => '/events/$id';
}

final routerProvider = Provider<GoRouter>(...);
class TikumApp extends ConsumerWidget { ... }
```

- [x] `main` must: `WidgetsFlutterBinding.ensureInitialized()`; `tz.initializeTimeZones()`; `Intl.defaultLocale = 'id_ID'`; `initializeDateFormatting('id_ID')`; configure `timeago` messages for `id`; initialize Supabase with `url: AppEnv.supabaseUrl, publishableKey: AppEnv.supabasePublishableKey`; assert required env values are non-empty; `runApp(const ProviderScope(child: TikumApp()))`.
- [x] Remove the hardcoded Supabase URL and publishable key from `main.dart`.
- [x] `TikumApp`: `MaterialApp.router`, locale `id_ID`, `FLocalizations.supportedLocales`, Forui delegates plus `GlobalMaterialLocalizations`, `GlobalWidgetsLocalizations`, `GlobalCupertinoLocalizations`; `theme: lightTheme.toApproximateMaterialTheme()`; builder wraps `FTheme(data: lightTheme)`, `FToaster`, `FTooltipGroup`.
- [x] Router initial location `/splash`. Add a refresh notifier fed by auth-state changes and profile-state changes.
- [x] Redirect rules:
  - `/splash`: no redirect.
  - Signed out: any non-login route → `/login`.
  - Signed in, profile loading or errored: no redirect (avoid a splash loop; the current screen shows retry).
  - Signed in, profile complete, route `/login`, `/onboarding`, or `/`: → `/calendar`.
  - Signed in, profile incomplete: any route except `/onboarding` and `/splash` → `/onboarding`.
- [x] Add all shell branches now, even if their screens are placeholders: `/calendar`, `/map`, `/explore`, `/profile`; root-level routes `/`, `/profile/edit`, `/events/new`, `/events/:id`, `/events/:id/edit`. The `/` route renders a blank placeholder and immediately redirects. Declare `/events/new` before `/events/:id` so the literal route wins. Put placeholder screens in `lib/features/<feature>/presentation/` and replace them in later tasks.
- [x] `splashReadyProvider` waits at least 2 seconds and loads static data. `SplashScreen` shows `assets/images/logo.png` and brand name; waits for static data and, when signed in, the profile; then `context.go('/')`. On failure show `Coba lagi` plus the Indonesian error; do not strand the user.
- [x] Login screen: brand, tagline, one button `Masuk dengan Google`. Disable while loading; toast on failure; no email/password UI.
- [x] Onboarding screen renders `ProfileFormScreen(isOnboarding: true)`; no back navigation.
- [x] Signed-out state must return to login after sign-out through the redirect.

**Done when:** launch goes splash → login or onboarding or shell, and no route can bypass the onboarding gate.

---

## Phase B — Shell and Shared UI

### Task 10: App shell, header, campus selector, bottom navigation

**Files:**
- Create: `lib/app/shell.dart`
- Create: `lib/app/widgets/app_header.dart`

**Depends on:** Tasks 6, 7, 9

**Interfaces produced:**
- `class AppShell extends ConsumerWidget` taking a `StatefulNavigationShell`.
- Router branch builder uses `AppShell(navigationShell: navigationShell)`.

- [x] `FScaffold` with `header: AppHeader()`, `footer: FBottomNavigationBar(...)`, `child: navigationShell`, `childPad: false`. When both use a top border, remove it from the scaffold footer or the navigation bar so it is not drawn twice.
- [x] Bottom destinations in order: `Kalender`, `Peta`, `Jelajah`, `Profil` with `FIcons.calendar`, `FIcon(FLucideIcons.map)`, `FIcons.search`, `FIcons.userRound`. Keep index in sync with `navigationShell.currentIndex`; tap calls `goBranch(index, initialLocation: index == currentIndex)`.
- [x] Header left: campus selector. Display `selectedCampus.shortName ?? name`, else `Pilih kampus`. Use `FPopoverMenu` listing campuses from static data. Selecting calls `CampusScope.select(id)` and does not update the profile.
- [x] Header right: current user avatar from `myProfileProvider.avatarUrl`, initials fallback. Tap → `/profile`.
- [x] In `AppShell`, when profile loads and campus scope is null, call `CampusScope.ensureInitialized(profile.campusId)` once.
- [x] Header campus change must scope Calendar, Map, and Explore; those screens react in Tasks 16–18.
- [x] Handle static data loading with a non-blocking placeholder; no modal spinner in the header.

**Done when:** the four destinations switch without losing branch state and campus selection is reflected globally.

---

### Task 11: Device location and search origin

**Files:**
- Create: `lib/core/location/location_repository.dart`
- Create: `lib/core/location/location_providers.dart`

**Depends on:** Tasks 3, 7

**Interfaces produced:**

```dart
class LocationRepository {
  Future<Position?> currentPosition();
}
final userLocationProvider = FutureProvider<Position?>(...);
final originLatLngProvider = FutureProvider<LatLng?>(...);
```

- [x] `currentPosition` checks location service enabled and permission. Request once; return null on denied/denied forever, timeout, or any platform failure. Never throw to the UI for a denied permission.
- [x] `userLocationProvider` caches the result for the session; do not prompt on every widget rebuild.
- [x] `originLatLngProvider` returns device location first, then selected campus coordinates, then null.
- [x] Use `LatLng` from `latlong2` at the provider boundary so map and distance code share one type.

**Done when:** feed/detail/map can ask for an origin once and always get a null-safe answer.

---

### Task 12: Event and guest models, feed query

**Files:**
- Create: `lib/features/events/domain/feed_sort.dart`
- Create: `lib/features/events/domain/event_summary.dart`
- Create: `lib/features/events/domain/event.dart`
- Create: `lib/features/events/domain/event_detail.dart`
- Create: `lib/features/events/domain/event_draft.dart`
- Create: `lib/features/events/domain/event_feed_query.dart`
- Create: `lib/features/events/domain/event_filters.dart`
- Create: `lib/features/events/domain/event_occupancy.dart`
- Create: `lib/features/guests/domain/guest.dart`
- Create: `lib/features/guests/domain/guest_details.dart`

**Depends on:** Task 3

**Interfaces produced:**

```dart
enum FeedSort { distance, time, guests } // wire: 'distance' | 'time' | 'guests'

class EventSummary {
  final String id, creatorId, title, locationName;
  final String? hostAlias, posterUrl;
  final int? categoryId, campusId, capacity;
  final double? latitude, longitude, distanceKm;
  final DateTime startAt, endAt;
  final int guestCount;
  final bool isJoined;
  final String status; // published | cancelled
}

class Event {
  // all columns from SPEC section 5.1 events table, plus mapPlaceId/status
}

class EventDetail {
  final Event event;
  final int guestCount;
  final List<int> majorIds;
  final Guest? myGuest;
}

class EventFeedQuery {
  final String search;
  final List<int> categoryIds, campusIds, majorIds;
  final DateTime? from, to; // UTC
  final bool onlyMapped;
  final double? userLat, userLng;
  final FeedSort sort;
  final int limit, offset;
  EventFeedQuery copyWith({...});
}

class EventFilters {
  final List<int> categoryIds, campusIds, majorIds;
  bool get isEmpty;
  EventFilters copyWith({...});
}

class EventDraft {
  // event columns needed for insert/update, majorIds included
}

class Guest {
  final String userId;
  final String? fullName, avatarUrl, message;
  final DateTime joinedAt;
}
class GuestDetails {
  final String userId;
  final String? fullName, studentNumber, faculty, message;
  final bool formCompleted;
  final DateTime joinedAt;
}
```

- [x] `EventSummary.fromFeedJson` reads snake_case RPC fields `guest_count`, `distance_km`, `is_joined`; defaults status to `published`.
- [x] `EventSummary.fromEventRow` reads nested `guests: [{count: n}]`, optional `status`, takes explicit `isJoined` and `distanceKm` arguments.
- [x] `EventDetail` is assembled by the repository from an event row, its nested count/majors, and the current user's guest row.
- [x] `EventFeedQuery` and `EventFilters` implement value equality and `hashCode` with `listEquals`/`Object.hashAll` so Riverpod families do not refetch forever.
- [x] `EventDraft.toJson()` converts every date to UTC ISO strings and excludes `majorIds` (saved separately) and `posterUrl` (saved through `setPoster`). `status` is included only for edits; create relies on the DB default.
- [x] Treat filter lists as immutable: `copyWith` replaces them and constructors wrap them with `List.unmodifiable`, so equality and provider families are stable.
- [x] `event_occupancy.dart` exposes `({int guests, int? capacity, OccupancyLevel level, String label}) occupancyOf(...)` with full at `guests >= capacity`, almost full at `guests >= 0.8 * capacity`, otherwise normal; labels come from `S`.
- [x] No `fromJson` casts a hidden profile column.

**Done when:** every screen can consume typed models without re-parsing raw maps.

---

### Task 13: Event and guest repositories

**Files:**
- Create: `lib/features/events/data/event_repository.dart`
- Create: `lib/features/guests/data/guest_repository.dart`

**Depends on:** Tasks 4, 6, 12

**Interfaces produced:**

```dart
class EventRepository {
  Future<List<EventSummary>> fetchFeed(EventFeedQuery query);
  Future<EventDetail> fetchDetail(String eventId);
  Future<List<EventSummary>> fetchHostedEvents(String userId);
  Future<List<EventSummary>> fetchJoinedEvents(String userId);
  Future<String> create(EventDraft draft);
  Future<void> update(String eventId, EventDraft draft);
  Future<void> replaceMajors(String eventId, List<int> majorIds);
  Future<void> setPoster(String eventId, String posterUrl);
  Future<void> delete(String eventId);
}

class GuestRepository {
  Future<List<Guest>> fetchGuests(String eventId);
  Future<Guest?> fetchMyGuest(String eventId, String userId);
  Future<void> join({required String eventId, required String userId, String? message, required bool formCompleted});
  Future<void> leave({required String eventId, required String userId});
  Future<void> kick({required String eventId, required String userId});
  Future<List<GuestDetails>> fetchGuestDetails(String eventId);
}

final eventRepositoryProvider = Provider<EventRepository>(...);
final guestRepositoryProvider = Provider<GuestRepository>(...);
```

- [x] `EventRepository` takes `SupabaseClient` and `GuestRepository`; its provider watches `guestRepositoryProvider`. This lets `fetchDetail` reuse `fetchMyGuest` without duplicating the guest query.
- [x] `fetchFeed` calls `rpc('events_feed', params: {...})` with all SPEC params. Map enum `FeedSort` to its wire value. Send null for empty filter lists and null date bounds; SQL defaults must still work.
- [x] `fetchDetail` runs the SPEC query `events.select('*, guests(count), event_majors(major_id)').eq('id', id).single()`, then `fetchMyGuest`. `*` on `events` is allowed; profiles are still forbidden.
- [x] `fetchGuests` selects exactly `user_id, message, joined_at, profiles(full_name, avatar_url)` and orders by `joined_at`. Never add `profiles(student_number)`.
- [x] `fetchGuestDetails` calls `rpc('event_guest_list', params: {'p_event_id': eventId})`.
- [x] `join` inserts `{event_id, user_id, message, form_completed}`; `leave` deletes by event and user; `kick` deletes by event and target user. Let RLS enforce host ownership.
- [x] `create` inserts the event, selects only `id`, and returns it. `update` updates by id. `replaceMajors` deletes all event-major rows then inserts the new list; skip the insert when the list is empty.
- [x] `fetchHostedEvents` selects explicit event columns plus `guests(count)`, filters by `creator_id`, includes cancelled events, orders newest start first. `fetchJoinedEvents` does two reads: guest `event_id`s for the user, then explicit event rows plus `guests(count)` with `.inFilter('id', ids)`; map rows with `isJoined: true`. Drop cancelled events from the joined list; cancelled events stay visible on the host tab and by direct detail link.
- [x] Every method catches `PostgrestException`/`StorageException` and throws `AppException(errorMessage(error))`. Mapping of `23505` belongs to the profile repository.
- [x] No widget calls Supabase directly.

**Done when:** all feed, detail, profile-tab, and guest mutations have one repository entry point.

---

### Task 14: Feed, detail, and profile-tab providers

**Files:**
- Create: `lib/features/events/providers/event_providers.dart`
- Create: `lib/features/guests/providers/guest_providers.dart`

**Depends on:** Tasks 11, 13

**Interfaces produced:**

```dart
final eventsFeedProvider = FutureProvider.autoDispose.family<List<EventSummary>, EventFeedQuery>(...);
final eventDetailProvider = FutureProvider.autoDispose.family<EventDetail, String>(...);
final eventGuestsProvider = FutureProvider.autoDispose.family<List<Guest>, String>(...);
final guestDetailsProvider = FutureProvider.autoDispose.family<List<GuestDetails>, String>(...);
final hostedEventsProvider = FutureProvider.autoDispose<List<EventSummary>>(...);
final joinedEventsProvider = FutureProvider.autoDispose<List<EventSummary>>(...);
```

- [x] Feed provider injects `originLatLngProvider` into `query` only when the sort is distance; pass `p_user_lat`/`p_user_lng` through the repository.
- [x] `eventDetailProvider` invalidates `eventGuestsProvider`, `eventsFeedProvider`, `hostedEventsProvider`, and `joinedEventsProvider` after join/leave/kick/delete through explicit `ref.invalidate` calls in the calling widget; do not couple repositories to providers.
- [x] Host/joined providers return empty lists for signed-out users instead of throwing.
- [x] `guestDetailsProvider` is only watched by host UI.

**Done when:** each screen can watch one provider and mutations have a clear invalidation list.

---

### Task 15: Shared event card, guest card, async view, filter sheet

**Files:**
- Create: `lib/features/events/presentation/widgets/event_card.dart`
- Create: `lib/features/guests/presentation/widgets/guest_card.dart`
- Create: `lib/features/events/presentation/widgets/event_filter_sheet.dart`
- Create: `lib/core/widgets/async_view.dart`

**Depends on:** Tasks 3, 7, 12

**Interfaces produced:**

```dart
class EventCard extends StatelessWidget {
  const EventCard({required this.event, this.onTap, this.showCancelled = false, super.key});
}

class GuestCard extends StatelessWidget {
  const GuestCard({required this.guest, this.onTap, this.onKick, super.key});
}

Future<EventFilters?> showEventFilterSheet(
  BuildContext context, {
  required EventFilters initial,
  required List<Category> categories,
  required List<Campus> campuses,
  required List<Major> majors,
});

class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    this.emptyMessage,
    this.isEmpty,
    this.onRetry,
    super.key,
  });
}
```

- [x] `EventCard` uses `FCard`: poster (`CachedNetworkImage` with `assets/images/placeholder.png` fallback), title, `formatCardDate`, `{n} bergabung`, distance when non-null, host alias. No distance row when null. Show a destructive `Dibatalkan` badge only when `showCancelled` and status is cancelled.
- [x] `GuestCard` uses `FAvatar` with initials fallback, full name (`Tamu` when RLS hides the profile row), message when present, and `timeago` for `joined_at`. Optional host actions call `onTap`/`onKick`.
- [x] `AsyncView` handles loading, error + retry, empty, and data. It is used by every async screen.
- [x] Filter sheet presents multi-select `FMultiSelect` for categories, campuses, and majors, with a `Terapkan` and `Bersihkan` action. Empty selection means no filter. It returns null when dismissed and preserves the initial selection on open.
- [x] Do not bake date ranges or sort into the filter sheet; those differ per screen.

**Done when:** three feeds can share cards and filters without duplicating layout code.

---

## Phase C — Feature Screens

### Task 16: Calendar screen

**Files:**
- Replace: `lib/features/calendar/presentation/calendar_screen.dart`
- Create: `lib/features/calendar/presentation/widgets/day_strip.dart`

**Depends on:** Tasks 10, 14, 15

**Interfaces produced:**
- Calendar branch screen at `/calendar`.
- `DayStrip` with `DateTime selectedDay` and `ValueChanged<DateTime> onSelected`.

- [x] Day strip starts at `jakartaToday()`, scrolls forward endlessly with `ListView.builder` and no item count. Each cell shows Indonesian short weekday + day number. Selected cell uses `primary` background and `primaryForeground`.
- [x] Default selected day is today. Selecting a day builds `p_from = dayRangeJakarta(day).from`, `p_to = range.to`.
- [x] Filters: category/campus/major multi-select through `showEventFilterSheet`; sort through `FSelect<FeedSort>` with labels `Jarak terdekat`, `Waktu`, `Jumlah tamu`. Default sort is distance.
- [x] Watch `campusScopeProvider`; when it changes, replace the campus selection in the current filters with `[scope]` (or empty when null). Do not silently change categories/majors.
- [x] Query uses `limit: 100`, `offset: 0`, no search, `onlyMapped: false`, selected day range.
- [x] Render `EventCard` list with `onTap` → `/events/{id}`. Empty state: friendly Indonesian copy. Error state: retry.
- [x] Show active filters as chips and a way to clear them.

**Done when:** selecting a day, filter, or sort refetches the day feed and refresh never loops.

---

### Task 17: Map screen

**Files:**
- Replace: `lib/features/map/presentation/map_screen.dart`
- Create: `lib/features/map/presentation/widgets/event_marker.dart`
- Create: `lib/features/map/presentation/widgets/marker_group.dart`

**Depends on:** Tasks 10, 11, 14, 15

**Interfaces produced:**
- Map branch screen at `/map`.

- [ ] `FlutterMap` uses OSM tiles at `https://tile.openstreetmap.org/{z}/{x}/{y}.png`, `userAgentPackageName: 'app.project.kel4'`, and visible OpenStreetMap attribution.
- [ ] Query: `onlyMapped: true`, `limit: 200`, sort distance when origin exists else time, campus scope applied, date span chips: `Hari ini`, `Minggu ini`, `Bulan ini`, `Bulan depan` built with Task 3 helpers. Default chip `Hari ini`.
- [ ] Filters: categories, campuses, majors via the shared filter sheet. Keep date chips separate.
- [ ] Group events by `latitude.toStringAsFixed(5)` + `longitude.toStringAsFixed(5)`. Within a group, top = max `guestCount`, tie → earliest `startAt`.
- [ ] Single marker: poster thumbnail + title; tap → `/events/{id}`. Stack marker: label `{top.title} dan {N} lainnya`; tap → `showFSheet` with `EventCard` list.
- [ ] User location dot only when `userLocationProvider` returns a real device position; never draw a dot for the campus fallback. Initial center: origin, else selected campus coordinates, else a Jakarta fallback. If the origin resolves after the first build, move the map once; do not recenter on later pans. Handle null coordinates safely.
- [ ] Stack label uses `N = group length - 1`; a group of one is always a single marker.
- [ ] Handle empty result with a non-blocking message over the map, and error with retry.
- [ ] Keep marker widgets small; do not rebuild the map options on every provider tick.

**Done when:** collisions stack correctly and every event with coordinates is reachable.

---

### Task 18: Explore screen

**Files:**
- Replace: `lib/features/explore/presentation/explore_screen.dart`
- Create: `lib/features/explore/providers/explore_controller.dart`

**Depends on:** Tasks 10, 14, 15

**Interfaces produced:**

```dart
class ExploreState {
  final List<EventSummary> events;
  final EventFeedQuery query;
  final bool hasMore;
  final bool loadingMore;
}
final exploreControllerProvider = AsyncNotifierProvider<ExploreController, ExploreState>(...);
```

- [ ] Explore includes past events: no default `from` or `to`.
- [ ] Search bar uses `FTextField` with a search icon. Debounce 400 ms with a `Timer`; cancel on dispose. Search applies to title and host alias through `p_search`.
- [ ] Filters: categories, campuses, majors, and an optional date range (two `FDateField.calendar` fields with a clear action). Sort defaults to time; allow distance and guests.
- [ ] Page size 20. `loadMore` increments offset by current event count, prevents duplicate concurrent loads, and stops when a page returns fewer than 20.
- [ ] Infinite scroll near the bottom triggers `loadMore`; footer shows loading while fetching.
- [ ] Reset offset to 0 whenever search, filters, sort, or campus scope changes.
- [ ] Empty state, initial loading, pagination error with retry. `EventCard` tap → `/events/{id}`.

**Done when:** debounced search and filters reset pagination correctly and past events are reachable.

---

### Task 19: Profile screen

**Files:**
- Replace: `lib/features/profile/presentation/profile_screen.dart`
- Create: `lib/features/profile/presentation/widgets/profile_header.dart`

**Depends on:** Tasks 6, 7, 14, 15

**Interfaces produced:**
- Profile branch screen at `/profile`.

- [ ] Watch `myProfileProvider`, static data, `joinedEventsProvider`, and `hostedEventsProvider`.
- [ ] Show avatar, full name, student number, email from `currentUserProvider`, campus name, major name, faculty. Handle missing values with a neutral Indonesian placeholder.
- [ ] Ellipsis menu with `Ubah profil` → `/profile/edit` and `Keluar`. Keluar confirms in a dialog, calls `authControllerProvider.notifier.signOut()`, and the router returns to login.
- [ ] `FTabs` with `Sebagai tamu` and `Sebagai penyelenggara`, each listing `EventCard` via `AsyncView`.
- [ ] Host tab has a `Buat acara` button → `/events/new`. Host cards pass `showCancelled: true` so `Dibatalkan` appears.
- [ ] Tapping any card opens `/events/{id}`. Error and empty states are distinct and friendly.
- [ ] Do not fetch another user's profile; there is no other-user profile screen.

**Done when:** both tabs show the correct event sets and the profile menu completes the edit/logout flows.

---

### Task 20: Event detail — display, join/leave, external actions

**Files:**
- Replace: `lib/features/events/presentation/event_detail_screen.dart`
- Create: `lib/features/events/presentation/widgets/join_dialog.dart`
- Create: `lib/features/events/presentation/widgets/event_map_preview.dart`
- Create: `lib/features/events/presentation/widgets/occupancy_badge.dart`

**Depends on:** Tasks 11, 14, 15

**Interfaces produced:**
- Root route `/events/:id`.
- `showJoinDialog` returns `({String? message, bool formCompleted})?`.

- [ ] Watch `eventDetailProvider(id)`. Display poster, title, host alias, category name, campus name, target majors or `Semua jurusan`, description, schedule, registration deadline, location name/detail, and form link.
- [ ] Form link opens externally through `url_launcher` with `LaunchMode.externalApplication`; hide when `form_url` is null.
- [ ] Occupancy badge from `occupancyOf`: only when capacity is non-null. Full uses destructive, almost full uses `AppColors.warning`, normal uses neutral. Labels `{n}/{capacity}` or `{n} bergabung`.
- [ ] Join/leave state comes from `detail.myGuest`:
  - Joined → `Keluar dari acara`, simple confirm dialog.
  - Not joined but cancelled, ended, registration closed, or full → disabled button plus the matching Indonesian reason.
  - Otherwise `Ikut acara` opens the join dialog.
- [ ] Join dialog: optional message `FTextField` with `maxLength: 280`; when `requires_form`, show the form link and required `FCheckbox` `Saya sudah mengisi semua formulir`. Confirm stays disabled until checked. Return `formCompleted: true` only when checked.
- [ ] After join/leave: toast, invalidate detail/guest/feed/profile-tab providers, and refresh.
- [ ] Distance: compute from `originLatLngProvider` and event coordinates; hide when either is missing. Embedded `FlutterMap` preview with one marker; no interaction or a disabled interaction flag. Hide the map preview and directions action when the event has no coordinates.
- [ ] `Tambah ke kalender` uses `add_2_calendar` with title, description, start, end, location. Import that package with a prefix because it also exports an `Event` type that clashes with the domain `Event`. `Petunjuk arah` tries a `geo:` intent, then Google Maps, then OSM directions with `url_launcher`; show a toast if no handler exists.
- [ ] Guest list below the details uses `GuestCard`s from `eventGuestsProvider`; show at most the full list as returned. Empty list message is friendly.
- [ ] Handle cancelled events: show the `Dibatalkan` badge and no join action.

**Done when:** a non-host can open, join, and leave an event, including the required-form path, with correct disabled reasons.

---

### Task 21: Event detail — host tools and guest management

**Files:**
- Modify: `lib/features/events/presentation/event_detail_screen.dart`
- Create: `lib/features/events/presentation/widgets/guest_details_sheet.dart`

**Depends on:** Task 20

**Interfaces produced:**
- Host ellipsis menu on event detail.
- `showGuestDetailsSheet(BuildContext, GuestDetails)`.

- [ ] Show the ellipsis menu only when `event.creatorId == currentUser.id`: `Ubah acara` → `/events/{id}/edit`; `Hapus acara` → confirm dialog → `EventRepository.delete` → toast → `context.go('/profile')` (or pop when possible); refresh profile tabs.
- [ ] Host can tap a guest card to fetch `guestDetailsProvider(eventId)` and show a sheet with full name, student number, faculty, form-completed status, message, and joined time. Show a loading state while the RPC runs.
- [ ] Host can kick from the guest card menu or the details sheet. Confirm dialog; call `GuestRepository.kick(eventId, userId)`; toast; invalidate detail, guests, and host profile tab.
- [ ] A non-host must not see host menu actions; RLS still enforces authorization.
- [ ] Cancelled events remain visible to the host and keep the `Ubah acara`/`Hapus acara` menu.

**Done when:** the host can edit, delete, inspect, and remove guests without exposing student numbers to non-hosts.

---

### Task 22: Event form — fields, validation, create/edit

**Files:**
- Replace: `lib/features/events/presentation/event_form_screen.dart`
- Create: `lib/features/events/presentation/widgets/event_form_fields.dart` if the screen grows too large

**Depends on:** Tasks 7, 13, 14, 15, 20

**Interfaces produced:**
- Route `/events/new` and `/events/:id/edit`.
- Form title `Buat acara` or `Ubah acara`.

- [ ] Load `eventDetailProvider(id)` in edit mode and prefill every field. In create mode start blank; `host_alias`, category, campus, target majors, deadline, capacity, form URL, and coordinates are optional unless validation says otherwise. If edit mode is opened by a non-creator, show an Indonesian error and pop; RLS still enforces the write.
- [ ] Fields: title, description, host alias, category (`FSelect<Category>`), campus (`FSelect<Campus>`), target majors (`FMultiSelect<Major>`, no selection = all), location name, location detail, start date/time, end date/time, registration deadline, capacity, form URL, requires-form switch.
- [ ] Use `FDateField.calendar` and `FTimeField.picker`; interpret entered values in `Asia/Jakarta` and convert to UTC with `toUtc` before saving.
- [ ] Validation mirrors the DB: title and location name required; end after start; requires-form needs a non-empty form URL; capacity null or greater than zero; latitude and longitude both present or both absent. Show field-level errors in Indonesian.
- [ ] Save:
  - Create → `EventRepository.create(draft)` returns the new id; keep the form on that event so poster upload becomes available; call `replaceMajors`.
  - Edit → `update`, then `replaceMajors` (delete then insert; empty list deletes all).
  - Disable double submit; show progress; toast success/failure.
- [ ] Edit mode exposes a `Batalkan acara` `FSwitch` that sets `status: 'cancelled'`; do not add a status field in create mode.
- [ ] After a create save, show a `Selesai` action back to the event detail. After an edit save, pop. In both cases invalidate event detail, feeds, and profile tabs that could show the event.
- [ ] Do not upload a poster in this task; the poster action is Task 23 and stays disabled until the event row exists.

**Done when:** create and edit save valid data, rejected data never reaches Supabase, and editing preserves target majors.

---

### Task 23: Event form — poster upload and map pin picker

**Files:**
- Modify: `lib/features/events/presentation/event_form_screen.dart`
- Create: `lib/features/events/presentation/widgets/map_pin_picker.dart`

**Depends on:** Tasks 4, 13, 22

**Interfaces produced:**
- `Future<LatLng?> showMapPinPicker(BuildContext, {LatLng? initial, LatLng? fallbackCenter})`.
- Poster section with its own `Unggah poster` action.

- [ ] Poster picker: `ImagePicker` with `maxWidth: 1280`, `imageQuality: 85`; preview selected image; upload only through `StorageRepository.uploadPoster` + `EventRepository.setPoster`.
- [ ] Disable poster upload until `_eventId != null` (event saved). In create mode show hint `Simpan acara dulu untuk mengunggah poster`. In edit mode enable immediately.
- [ ] Poster save is independent from data save and from `replaceMajors`; saving data must not re-upload the poster.
- [ ] Map pin picker: full-screen or dialog `FlutterMap` with OSM tiles and `userAgentPackageName: 'app.project.kel4'`. Tap sets a pin; confirm returns `LatLng`; cancel returns null. Initial center: existing pin, else selected campus, else origin, else Jakarta fallback.
- [ ] Both `latitude` and `longitude` are written together from the picker; a `Hapus pin` action clears both. Never send only one.
- [ ] After saving the pin, return to the form and show the coordinates; validation in Task 22 still applies on submit.
- [ ] Use cache-busted poster URLs returned by storage; do not append the cache-bust query twice. After a poster save, refresh event detail and feeds so the new image appears.

**Done when:** an existing event can change its poster without touching data fields, and coordinates are always written as a pair.

---

### Task 24: Final integration and static audit

**Files:**
- Modify: any file with an integration gap
- Modify: `docs/SPEC.md` only if implementation forced a real deviation

**Depends on:** Tasks 1–23

- [ ] Replace every remaining placeholder screen from Task 9 with the real screen built in Tasks 16–19.
- [ ] Verify every navigation target points to a declared route: event detail, edit, create, profile edit, login, onboarding.
- [ ] Audit all literals: user-facing strings live in `S`; no hardcoded colors outside `lib/core/theme/`; no `print`; no `select('*')` on `profiles`; no Supabase calls in `presentation/`.
- [ ] Audit async states: Calendar, Map, Explore, Profile, Event Detail, Event Form, Profile Form, and Login all handle loading/empty/error.
- [ ] Audit timezone: every database write uses UTC ISO strings; every display formats with `Asia/Jakarta` and `id_ID`.
- [ ] Audit join/leave/kick/delete flows for provider invalidation; no stale guest count or stale `is_joined`.
- [ ] Remove unused imports and unused generated theme fields only when they are not referenced.
- [ ] Run `dart format lib` and `flutter analyze`; fix all findings.

**Done when:** the full SPEC flow is wired, `flutter analyze` is clean, and no task leaves a placeholder or a hidden authorization shortcut.

---

### Task 25: Play Store release preparation

**Files:**
- Modify: `pubspec.yaml`
- Modify: `android/app/build.gradle.kts`
- Modify: `android/app/src/main/AndroidManifest.xml`
- Modify: `README.md`
- Create: `android/key.properties.example`
- Create: `docs/RELEASE.md`

**Depends on:** Task 24

**Interfaces produced:**
- Signed release App Bundle for package `app.project.kel4`.
- Android app label `Tikum`, launcher icon generated from `assets/images/logo.png`.
- `docs/RELEASE.md` release, signing, Google OAuth, and Play Console checklist.

- [ ] Set `pubspec.yaml` `version: 1.0.0+1` and replace the default description with a Tikum description. Keep the package ID `app.project.kel4`; changing it requires new Google OAuth clients and is out of scope.
- [ ] Add `flutter_launcher_icons` as a dev dependency only after verifying the current package version on pub.dev. Configure it with `image_path: assets/images/logo.png`, `ios: false`, `adaptive_icon_background: "#FFFFFF"`, `adaptive_icon_foreground: assets/images/logo.png`; run `dart run flutter_launcher_icons` and verify the generated Android mipmaps/adaptive icon files exist.
- [ ] Change `android:label` in `android/app/src/main/AndroidManifest.xml` from `tikum` to `Tikum`. Keep existing permissions and `<queries>` entries unchanged.
- [ ] Configure release signing in `android/app/build.gradle.kts`: load `key.properties` from `rootProject.file("key.properties")`, create a `release` signing config from `keyAlias`, `keyPassword`, `storeFile`, `storePassword`, and set `buildTypes.release.signingConfig` to it. `storeFile` is relative to the `android/` directory. Do not leave the debug signing config on release builds.
- [ ] Create `android/key.properties.example` with placeholder `storePassword`, `keyPassword`, `keyAlias=upload`, and `storeFile=upload-keystore.jks`. Confirm `android/key.properties`, `*.jks`, `*.keystore`, and `env.json` are gitignored; never commit the real keystore or passwords.
- [ ] Create `docs/RELEASE.md` covering:
  - `keytool -genkeypair -v -keystore android/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`, creating `android/key.properties`, and safe key backup.
  - Google Cloud OAuth: add the upload key SHA-1 for local release testing; after the first Play upload, add the Play App Signing SHA-1 from Play Console → App integrity to the Android OAuth client, then verify Google sign-in from an internal testing release.
  - `flutter build appbundle --release --dart-define-from-file=env.json` and the output path `build/app/outputs/bundle/release/app-release.aab`.
  - Play Console checklist: app details, Indonesian store listing copy (`Tikum — Campus Life`, short description ≤ 80 characters, full description), screenshots, feature graphic, content rating, data safety, and a public HTTPS privacy-policy URL.
  - Data safety inventory: Google account email, name, avatar, student number, campus, major, faculty, event/guest content; device location is used on-device and is not stored by the app. Leave legal entity/contact placeholders for the owner to fill.
  - Version bump rule: every Play upload needs a greater build number in `version: x.y.z+N`.
- [ ] Update `README.md` with a short Release section linking to `docs/RELEASE.md` and the signed AAB command.
- [ ] Locally generate an upload keystore and `android/key.properties` if absent, run `flutter build appbundle --release --dart-define-from-file=env.json`, and verify the AAB exists and is non-empty. Run `dart format lib` and `flutter analyze`.
- [ ] Verify `git status --short` contains no `env.json`, keystore, password, or `key.properties` file.

**Done when:** a signed release App Bundle builds with the production env file, the app has the Tikum label/icon and release signing config, and `docs/RELEASE.md` covers the remaining Play Console and OAuth steps without any secret committed.
