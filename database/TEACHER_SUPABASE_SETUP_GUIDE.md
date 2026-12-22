MEMBER ACCOUNT
email: member@urbannest.com
password: member123

ADMIN ACCOUNT
email: admin@urbannest.com
email: admin123

# UrbanNest Supabase Setup Guide for the Teacher


This guide sets up UrbanNest in a new Supabase project for demonstration or marking.

## 1. Create a new Supabase project

Create a separate project for testing. Do not use your existing production project for the fresh setup.

Wait until the project is ready, then open **SQL Editor → New query**. For each SQL file below, copy its entire contents into a new query, select **Run**, and check the Results pane for errors. Run one file at a time.

## 2. Run the database SQL in this order

### First: create the base schema

Run `database/supabase_fresh_rebuild_DESTRUCTIVE.sql`.

This creates the UrbanNest tables, relationships, row-level security policies, storage buckets, and main database functions.

**Warning:** This script drops and recreates UrbanNest application tables. It deletes existing users, products, orders, rewards, and other rows in those tables. Run it only on a new/empty project or when you intentionally want to reset the database.

### Second: add reward catalogue rules

Run `database/supabase_reward_gift_catalogue_guards.sql`.

The app uses the `get_trending_products` function from this script. It also adds database guards for reward gifts and free products in the cart.

### Third: apply the app migrations

Run each migration in this order, one at a time:

1. `database/migrations/20261125_address_contact_fields.sql`
2. `database/migrations/20261125_get_my_permissions.sql`
3. `database/migrations/20261125_order_item_snapshots.sql`
4. `database/migrations/20261129_cancel_order_rpc.sql`
5. `database/migrations/20261129_manager_staff_access_and_reports.sql`
6. `database/migrations/20261129_mark_order_seen_rpc.sql`
7. `database/migrations/20261129_update_order_status_rpc.sql`
8. `database/migrations/20261130_claim_reward_voucher_rpc.sql`
9. `database/migrations/20261130_signup_profile_from_auth_trigger.sql`
10. `database/migrations/20261208_atomic_order_stock.sql`
11. `database/migrations/20261208_chat_attachments_storage.sql`
12. `database/migrations/20261208_voucher_nonnegative_guards.sql`
13. `database/migrations/20261209_chat_attachment_member_read.sql`

Some migrations update functions or columns already present in the base rebuild. Run them to apply the current migration versions, especially the signup trigger that securely creates member profiles from Supabase Auth. The December migrations make stock deduction happen in the database for both cart and direct purchases, create private storage for chat photos and documents, let each member read attachments referenced in their own support thread, and reject negative voucher values in the database. The member-read policy keeps the bucket private; it does not grant public access to chat files.

If a query returns an error, stop and resolve it before running the next migration.

## 3. Configure Supabase Authentication URLs

In Supabase Dashboard, open **Authentication → URL Configuration** and set:

- **Site URL:** `io.supabase.urbannest://reset-callback/`
- **Redirect URL allowlist:** `io.urbannest.app://reset-password`

These match the Android deep-link intent filters in `member_app/android/app/src/main/AndroidManifest.xml`. The app uses the Site URL for the default Auth callback and the allowlisted URL for password reset emails. If you change either value, update the app's Android manifest as well.

## 4. Configure and run the Flutter apps

For the member app, open `member_app/lib/utils/constants.dart` and set:

- `SupabaseConfig.url` to the new Supabase Project URL.
- `SupabaseConfig.anonKey` to its publishable/anon key.

Do not put the Supabase service-role key or PayPal secrets in Flutter source code.

From the `member_app` folder:

```powershell
flutter pub get
flutter run
```

For the admin web app, configure its Supabase URL and publishable/anon key, then run from `admin_web`:

```powershell
flutter pub get
flutter run -d chrome
```

The database rebuild does not seed products. Add test products through the admin app after setup.

## 5. Deploy Supabase Edge Functions

The project contains these function sources:

- `supabase/functions/manage-staff/index.ts`
- `supabase/functions/create-order/index.ts`
- `supabase/functions/capture-order/index.ts`

Deploy all three to the teacher's Supabase project before testing the matching features.

For PayPal sandbox testing, configure these Supabase Edge Function secrets:

- `PAYPAL_ENV=sandbox`
- `PAYPAL_CLIENT_ID` — sandbox app client ID
- `PAYPAL_SECRET` — sandbox app secret

Keep secret values in Supabase Edge Function secrets, never in the app, SQL files, or this guide. The PayPal functions also use Supabase's `SUPABASE_URL` and `SUPABASE_ANON_KEY` environment values to validate the signed-in user.

The current create-order function accepts the amount sent by the app. Before using live payments, verify payment amounts against trusted server-side order or wallet data.

## 6. SQL files that are not part of normal first-time setup

Do not run every SQL file in the folder:

- `supabase_safe_upgrade_existing_project.sql` is an alternate path for an existing project; do not run it after the fresh rebuild.
- `repair_manager_member_visibility.sql` is for a specific manager/member visibility repair.
- `legacy_voucher_seed_REVIEW_BEFORE_USE.sql` is a legacy voucher seed script with broad policies; do not run it without reviewing and replacing those policies.
- `wallet_messages_badges_upgrade.sql` is an older standalone upgrade; the full rebuild already includes its functions.

The saved queries under Supabase SQL Editor → Private are separate copies. Use the SQL files in this project as the handover source.

## Existing production project

Never run `supabase_fresh_rebuild_DESTRUCTIVE.sql` on an existing database containing data you need. For an existing project, back it up and compare its schema with the safe upgrade and migration files before applying changes.
