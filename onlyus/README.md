# ONLYUS — private space for two

ONLYUS is a self-hosted couples app built with React, TypeScript, Vite, Tailwind, Supabase, and Capacitor. It is designed for two approved people per deployment, not for public registration or multi-tenant hosting.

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

`VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` are the client-side Supabase URL and publishable/anon key. For self-hosted role labels, set `VITE_PRIMARY_USER_EMAIL` to the normalized email address of the person who should be shown as the primary profile. The other approved account is assigned the partner profile. If this variable is omitted, the app uses a generic fallback role; configure it for consistent partner labels across devices.

Firebase web configuration, LiveKit endpoint, TURN values, Tenor key, and VAPID public key are optional only for features that use those services. Server-side secrets such as LiveKit API credentials, Supabase secret/service-role keys, TURN shared secret, VAPID private key, and FCM service-account JSON belong only in Vercel server environment settings or Supabase Edge Function secrets. Never prefix privileged values with `VITE_`.

## Supabase setup

Create a new Supabase project owned by your couple. Review all SQL before applying it, then run every file under `supabase/migrations/` in ascending numeric order. The migrations are additive, but they modify schema, policies, triggers, and functions. Do not apply them to a production project until you have reviewed the diff and taken a backup.

Configure Auth to disallow public sign-ups. Add only the two intended accounts to `approved_users`, create/invite those users through Supabase Auth, and set the correct redirect URLs for your own deployment. Keep the `private-media` bucket private. Run `supabase/tests/rls_test.sql` in a disposable local/test database and manually verify both approved and unapproved account access before real use. The SQL test file describes its own prerequisites.

The Edge Functions in `supabase/functions/` support optional server-side cleanup, scheduled reminders, push delivery, signaling, and TURN credentials. Review each function and configure only those services you intend to use.

## Vercel deployment

Import the repository and set the Vercel Root Directory to `onlyus`. Use `npm ci` as the install command, `npm run build` as the build command, and `dist` as the output directory. Add only the required client-side values (`VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, and `VITE_PRIMARY_USER_EMAIL`) to the appropriate deployment environments. Add optional public keys only when their features are configured. Keep privileged server keys in server-only environment variables or Supabase Function Secrets. Configure Supabase Auth redirect URLs using your own domain.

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

Use fabricated test accounts and media when filing issues. Read the repository-level [`SECURITY.md`](../SECURITY.md). The GitHub repository is public, but the maintainer has not selected a software license yet; there is no `LICENSE` file, so permission to reuse, modify, or redistribute the code is not granted by this README. See the repository-root README for the current licensing notice.
