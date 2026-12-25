# Tikum — Campus Life

Temukan acara dan kegiatan di kampus. Dari orang kampus untuk orang kampus.

## Requirements

- Flutter stable
- A Supabase project (free tier)
- Google Cloud OAuth clients for Android and Web

## Setup

1. Create a Supabase project.
2. In the Supabase SQL Editor, run `supabase/schemas/001_init_schema.sql`, then `supabase/schemas/002_rpc_schema.sql`.
3. Seed the `campuses`, `majors`, and `categories` tables through the SQL Editor.
4. Create Google OAuth clients:
   - Web client: use its client ID as `GOOGLE_WEB_CLIENT_ID`.
   - iOS client: use its client ID as `GOOGLE_IOS_CLIENT_ID`.
   - Android client: register the app package `app.project.kel4` and the debug/release SHA-1.
5. In Supabase Auth, enable the Google provider with the Web client ID and secret.
6. Create `env.json` from `env.example.json` and fill every key.
7. Verify the public `avatars` and `posters` storage buckets exist.

## Run

```bash
flutter run --dart-define-from-file=env.json
```

## Notes

- `env.json` is gitignored. Never commit it or any key.
- The app is Android-first. The database stores UTC; the UI renders `Asia/Jakarta`.
- Database schema files are applied manually and are forward-only.

## Release

See [docs/RELEASE.md](docs/RELEASE.md) for signing, Google OAuth, Play Console, and data safety steps.

```bash
flutter build appbundle --release --dart-define-from-file=env.json
```
