# ONLYUS — Self-Hosting Setup Guide

Use this guide for a new deployment you control. Never reuse the original maintainer's project, production domain, accounts, or credentials. Provision one separate backend per couple; the app is designed for exactly two approved users and is not a multi-tenant public service.

## 1. Create and configure Supabase

Create a new Supabase project and copy its Project URL and publishable/anon key into `onlyus/.env.local` as `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY`. Keep the project secret/service-role key out of the browser and out of Git. Review every SQL migration in `supabase/migrations/` and apply them to a disposable project first, in ascending numeric order. The RLS test is in `supabase/tests/rls_test.sql`; read its prerequisites and run it against a test database.

Disable public sign-ups in Supabase Auth. Create or invite only the two intended accounts and add their email addresses to `approved_users` using the database's approved-user mechanism. Configure Auth redirect URLs and SMTP for your own domain and email provider. Keep the `private-media` storage bucket private. Enable extensions only when a reviewed migration or function requires them.

## 2. Configure profile roles

Set `VITE_PRIMARY_USER_EMAIL` to the first partner's email in `.env.local`, Vercel, and any build environment. The other approved account is assigned the partner profile. Do not commit real emails; use local environment settings and deployment secrets/configuration.

## 3. Configure optional services

Calls over restrictive networks need a TURN provider, or configure LiveKit according to the call implementation. Web push needs VAPID keys; Android push needs a Firebase project and an FCM service account. Store private keys and service-account JSON only in Supabase Function Secrets or Vercel server-side environment variables. Only set public client values (such as a Supabase publishable key or VAPID public key) in `VITE_*` variables. Review Edge Functions before deploying them and schedule cleanup/reminder jobs only if those features are desired.

## 4. Deploy the web app

Connect your own GitHub fork to Vercel. Set the Root Directory to `onlyus`, install command to `npm ci`, build command to `npm run build`, and output directory to `dist`. Add the Supabase URL, publishable key, and primary profile email for each environment. Add optional public values only for enabled features. Keep privileged keys server-only. Add your Vercel domain to Supabase Auth's allowed redirect URLs and verify preview and production separately.

## 5. Build Android (optional)

Follow [INSTALL_ANDROID.md](INSTALL_ANDROID.md). If enabling Firebase push, configure your own Firebase project and use a local `google-services.json` file ignored by Git. For signed APKs, keep release keystores and passwords in a secure store and GitHub Actions secrets; never commit them.

## 6. Verify before inviting users

Run `npm run typecheck`, `npm test`, `npm run lint`, and `npm run build`. Test with two disposable approved accounts and a third unapproved account. Confirm the third account cannot sign in or access records, that private storage URLs expire, and that each couple-only table obeys its RLS policy. Do not use production data for the test.
