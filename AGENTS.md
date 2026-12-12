# AGENTS.md — Tikum

Flutter app. Campus events. Supabase backend. Forui UI. Lucide icons (`FIcons`).

## Read first

**Read `docs/SPEC.md` fully before any task.** It holds product, data, screens, conventions.
Spec wins over skills and defaults. If unclear or conflicting, ask the user.

## Hard rules

- UI text in Indonesian. Code, comments, commits in English.
- Light theme only. Orange brand. No hardcoded colors.
- Timezone `Asia/Jakarta`. DB stores UTC.
- State: `flutter_riverpod`. Routing: `go_router`. No codegen, no freezed.
- Use forui `F*` widgets and `FIcons`. No other icon package.
- Supabase calls only inside repositories.
- Never `select('*')` on `profiles`. `student_number` is hidden. Use `my_profile()` / `event_guest_list()`.
- Static tables (`campuses`, `majors`, `categories`) are read-only.
- Never use `service_role` key in app. Never commit `env.json` or keys.
- Add packages only if needed. Verify on pub.dev. Never invent names.
- Free tier and free tools only.
- Schema change → edit `supabase/schemas/*.sql` and update `docs/SPEC.md` section 5.
- Done = `flutter analyze` clean and relevant tests pass.

## Skills

Load before related work:

- forui: setup, theming, styling, layout-navigation, content-components, controls, forms-inputs, overlays-feedback, hooks-icons-localization, best-practices, cli, widget-previews
- supabase, supabase-postgres-best-practices

Run app: `flutter run --dart-define-from-file=env.json`
