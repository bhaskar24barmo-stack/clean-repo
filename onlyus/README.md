# ONLYUS — private space for two

ONLYUS is a self-hostable couples app built with React, TypeScript, Vite, Tailwind, Supabase, and Capacitor. Each account can create one private couple space and invite one partner; Supabase row-level security (RLS) isolates each couple from every other couple. Signing up creates an account only—it does not automatically create a couple or grant access to another user’s data.

## V1 feature set

The current codebase includes private chat and media, voice/video calling, offline message retry, disappearing messages, scrapbook memories and albums, shared/private journal entries, shared notes, date planning, countdowns, a bucket list, daily questions, mood check-ins, push-notification scaffolding, installable PWA support, and Android packaging. Some capabilities require external services and are not enabled by a plain local build; see [Human Setup Steps](docs/HUMAN_STEPS.md) and [Remaining infrastructure](TODO.md).

## Prerequisites

Use Node.js 22.x or 24.x and npm. A running application requires a Supabase project. Calls, push notifications, Android builds, and optional GIF search need additional provider configuration. Do not point a fresh clone at the maintainer's production services.

## Local development

```bash
cp .env.example .env.local
# Edit .env.local with values from your own Supabase project.
npm ci
npm run dev
```

The app can render in a limited prototype mode without Supabase credentials, but authentication and synchronized features will not work. Do not add credentials to source control. Values prefixed with `VITE_` are compiled into the browser bundle and must never contain privileged secrets.

## Required environment

`VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are the client-side Supabase URL and publishable/anon key. These are intentionally public client values; database RLS, not secrecy of the anon key, is the tenant boundary. `VITE_PRIMARY_USER_EMAIL` is retained for legacy display-role behavior and is not an authorization control. If omitted, the app uses a generic fallback role.

Firebase web configuration, LiveKit endpoint, TURN values, Tenor key, and VAPID public key are optional only for features that use those services. Server-side secrets such as LiveKit API credentials, Supabase secret/service-role keys, TURN shared secret, VAPID private key, and FCM service-account JSON belong only in Vercel server environment settings or Supabase Edge Function secrets. Never prefix privileged values with `VITE_`.

## Supabase setup

Create a Supabase project for your deployment. Review all SQL before applying it, then run every file under `supabase/migrations/` in ascending numeric order. Migration `0007_public_couple_onboarding.sql` enables public account creation without auto-pairing, adds one-couple-per-account membership enforcement, and implements hashed, expiring, one-time partner invites. It modifies schema, policies, triggers, and functions. Do not apply it to production until you have reviewed the diff, verified the target project, and taken a backup.

Enable email/password signup in Supabase Auth, configure email SMTP and confirmation requirements, and add your local and production origins to the Auth redirect allow-list. Invite links contain a one-time bearer code: share them privately, and regenerate a pending invite if it is exposed. The database stores only a SHA-256 digest, expires codes after seven days, rejects reuse and self-joining, and permits at most two members per couple. Keep the `private-media` bucket private and review storage policies as part of each deployment. Run `supabase/tests/multi_couple_onboarding_test.sql` and `supabase/tests/rls_test.sql` only against a disposable Supabase-compatible database; the tests roll back their changes but are not substitutes for reviewing all table and Storage policies.

The Edge Functions in `supabase/functions/` support optional server-side cleanup, scheduled reminders, push delivery, signaling, and TURN credentials. Review each function and configure only those services you intend to use.

## Vercel deployment

Import the repository and set the Vercel Root Directory to `onlyus`. Use `npm ci` as the install command, `npm run build` as the build command, and `dist` as the output directory. Add the required client-side values (`VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`) to the appropriate deployment environments. Add optional public keys only when their features are configured. Keep privileged server keys in server-only environment variables or Supabase Function Secrets. Configure Supabase Auth redirect URLs using your own domain. Never publish a service-role or secret key in Vite variables, GitHub, or client bundles.

## Android

The Android project is a Capacitor wrapper. See [Android installation/build notes](docs/INSTALL_ANDROID.md). Do not commit `google-services.json`, release keystores, base64 versions of secrets, or keystore passwords.

## Checks

```bash
npm run typecheck
npm test
npm run lint
npm run build
```

## Privacy and open-source status

Use fabricated test accounts and media when filing issues. Read the repository-level [`SECURITY.md`](../SECURITY.md). The project is licensed under the [MIT License](../LICENSE); third-party assets, libraries, and services remain subject to their own terms.
