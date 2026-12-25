# Tikum Release Guide

Release preparation for the Android app `app.project.kel4` (label `Tikum`).
Never commit `android/key.properties`, `*.jks`, `*.keystore`, `env.json`, or real passwords.

## 1. Upload keystore

Generate the upload keystore once from the repository root:

```bash
keytool -genkeypair -v -keystore android/upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` next to the keystore using `android/key.properties.example` as the template:

```properties
storePassword=<your-store-password>
keyPassword=<your-key-password>
keyAlias=upload
storeFile=upload-keystore.jks
```

`storeFile` is resolved relative to the `android/` directory by `android/app/build.gradle.kts`.

Back up `android/upload-keystore.jks` and its passwords in a safe place outside the repository (for example a password manager and encrypted offline storage). Losing the upload key blocks future updates unless Play App Signing recovery is available. If the key is compromised, request an upload key reset from Play Console.

## 2. Google OAuth for release builds

Release builds use a different signing certificate from debug builds.

1. Get the upload key SHA-1:

   ```bash
   keytool -list -v -keystore android/upload-keystore.jks -alias upload
   ```

2. In Google Cloud Console, add the upload key SHA-1 to the Android OAuth client for package `app.project.kel4`. Use this for local release testing.
3. After the first Play Console upload, open Play Console → App integrity and copy the Play App Signing certificate SHA-1. Add it to the same Android OAuth client.
4. Upload a new release to the internal testing track and verify Google sign-in works from that release.

Package ID changes require new Google OAuth clients and are out of scope for this release.

## 3. Build the signed App Bundle

```bash
flutter build appbundle --release --dart-define-from-file=env.json
```

Output: `build/app/outputs/bundle/release/app-release.aab`.

Verify the bundle is signed with the upload key before uploading. Every Play Console upload needs a greater build number; bump `version: x.y.z+N` in `pubspec.yaml` (for example `1.0.0+2`) before each new upload.

## 4. Play Console checklist

- [ ] App details: name `Tikum`, category, default language Indonesian.
- [ ] Store listing copy (Indonesian):
  - App title: `Tikum — Campus Life`
  - Short description (max 80 characters): `Temukan acara dan kegiatan kampus di sekitarmu.`
  - Full description: `Tikum membantu mahasiswa menemukan acara dan kegiatan kampus, mulai dari seminar, lomba, hingga kegiatan organisasi. Jelajahi acara lewat kalender, peta, atau pencarian, lalu daftar dan ikut serta langsung dari aplikasi. Penyelenggara juga dapat membuat acara, mengelola tamu, dan mengunggah poster.`
- [ ] Screenshots for phone form factor (calendar, map, explore, event detail, profile/event creation).
- [ ] Feature graphic and app icon (`assets/images/logo.png` source).
- [ ] Content rating questionnaire.
- [ ] Data safety form using the inventory below.
- [ ] Public HTTPS privacy-policy URL.
- [ ] Internal testing release verified before production rollout.
- [ ] Legal entity / developer name: `<LEGAL_ENTITY>`
- [ ] Support contact / privacy-policy contact: `<CONTACT_EMAIL>`

## 5. Data safety inventory

| Data | Collected | Purpose / notes |
| --- | --- | --- |
| Google account email | Yes | Account sign-in and profile display |
| Name | Yes | Profile and event guest/creator display |
| Avatar | Yes | Profile photo stored in Supabase Storage |
| Student number (NIM) | Yes | Profile and guest verification; hidden from public profile lists |
| Campus | Yes | Campus-scoped event discovery |
| Major | Yes | Event targeting and profile |
| Faculty | Yes | Profile and guest details |
| Event and guest content | Yes | User-created events, posters, guest messages, and form status |
| Device location | Used on-device | Used to sort events by distance and center the map; not stored by the app |

Data is encrypted in transit and authentication is handled through Supabase/Google OAuth. Leave `<LEGAL_ENTITY>` and `<CONTACT_EMAIL>` for the app owner to fill before publishing.

## 6. Version bump rule

Every Play upload requires a higher build number than the previous upload. Edit `version: x.y.z+N` in `pubspec.yaml`, for example `version: 1.0.1+2`.
