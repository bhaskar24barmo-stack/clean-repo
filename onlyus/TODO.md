# ONLYUS — Roadmap & Status

## Implemented in the repository

- Public email/password account registration, password recovery, device/session controls, local PIN lock, and RLS-protected Supabase data.
- Secure couple onboarding: authenticated users create or join a two-member space with a hashed, expiring, one-time invite code; each account may belong to only one couple.
- Private real-time chat with reactions, receipts, message search, offline outbox, pagination, media handling, and disappearing-message support.
- Voice/video call flows, WebRTC signaling, optional LiveKit integration, call UI, and Android Capacitor shell.
- Shared memories, albums, favorites, date-based views, journal entries, shared notes, date planning, countdowns, bucket list, daily questions, mood check-ins, and relationship milestones.
- PWA install flow, notification center, theme settings, backup/export utilities, and an Android build workflow.
- Contributor onboarding, security-reporting guidance, and test/lint/build checks.

## Before each deployment

- Create a separate Supabase project for the deployment, review and apply migrations in order only after a backup, enable signup and email confirmation, keep storage private, and validate RLS tests on a disposable database.
- Configure Supabase Auth SMTP, site URL, and redirect allow-list for local and production origins.
- Set up TURN credentials for dependable calls on restrictive mobile/NAT networks, or use a separately configured LiveKit service.
- Configure VAPID keys and provider credentials only if using web/Android push. Review and schedule cleanup/reminder Edge Functions only when required.
- Test and monitor the deployed build with independent test couples, including attempts to read or join another couple’s data.

## Open-source readiness

- [ ] Create the clean public GitHub release repository and connect the selected Vercel project after its owner confirms the intended Supabase project.
- [ ] Replace remaining original-couple branding/artwork in the app shell with neutral, redistributable defaults and verify all asset licenses.
- [ ] Execute SQL integration and concurrency tests against a disposable Supabase project; audit every shared/private table and Storage policy.
- [ ] Document supported browser/Android versions and tested deployment configuration.
