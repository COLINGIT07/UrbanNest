# UrbanNest Furniture App

UrbanNest contains a Flutter member app, a Flutter web admin dashboard, and a Supabase backend.

## Project contents

- `member_app/` — Android member app built with Flutter.
- `admin_web/` — web admin dashboard built with Flutter.
- `database/` — Supabase schema, migrations, and setup documentation.
- `supabase/functions/` — Edge Function source currently included in this repository.

## Supabase setup

For a new Supabase project, follow the detailed [Teacher Supabase Setup Guide](database/TEACHER_SUPABASE_SETUP_GUIDE.md). It gives the SQL execution order and explains which scripts are destructive, optional, or for repairs.

Important:

- Use a new/empty Supabase project for the fresh rebuild script. It drops and recreates UrbanNest application tables.
- Do not run every SQL file. Some are alternate upgrade paths or one-off repairs.
- The database rebuild does not seed product catalogue records.
- The SQL files in this repository are the project handoff source. Saved SQL Editor queries in the Supabase Dashboard are separate copies.
- Never put a Supabase service-role key or PayPal secret in Flutter source.

## Configure and run the member app

1. Open `member_app/lib/utils/constants.dart`.
2. Configure `SupabaseConfig.url` and `SupabaseConfig.anonKey` with the project URL and publishable/anon key for the Supabase project.
3. From `member_app/`, run:

```powershell
flutter pub get
flutter run
```

To build an Android release APK:

```powershell
flutter build apk --release
```

## Configure and run the admin web app

Configure its Supabase project settings with the same project URL and publishable/anon key. From `admin_web/`, run:

```powershell
flutter pub get
flutter run -d chrome
```

## Edge Functions and PayPal

The member app invokes Supabase Edge Functions `create-order` and `capture-order` for PayPal checkout. Their source is included at `supabase/functions/create-order/index.ts` and `supabase/functions/capture-order/index.ts`. The `manage-staff` source is at `supabase/functions/manage-staff/index.ts`.

For sandbox testing, configure `PAYPAL_ENV=sandbox`, `PAYPAL_CLIENT_ID`, and `PAYPAL_SECRET` as Supabase Edge Function secrets. Never put PayPal secrets in SQL tables or Flutter source. Deploy these functions to the teacher's Supabase project before testing. The current create-order function accepts the amount sent by the app; before live use, verify payment amounts against trusted server-side data.



## Database file guide

- `database/supabase_fresh_rebuild_DESTRUCTIVE.sql` — full fresh-project rebuild; deletes existing UrbanNest table rows.
- `database/supabase_safe_upgrade_existing_project.sql` — alternate additive upgrade path for an existing project.
- `database/migrations/` — smaller app migrations, applied as described in the setup guide.
- Other SQL files are feature-specific, optional seeds, or manual repairs; see the setup guide before running them.

