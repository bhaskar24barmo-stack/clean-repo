# ONLYUS — Roadmap & Status

## Implemented in the repository

- Invite-only two-account authentication, password recovery, device/session controls, local PIN lock, and RLS-protected Supabase data.
- Private real-time chat with reactions, receipts, message search, offline outbox, pagination, media handling, and disappearing-message support.
- Voice/video call flows, WebRTC signaling, optional LiveKit integration, call UI, and Android Capacitor shell.
- Shared memories, albums, favorites, date-based views, journal entries, shared notes, date planning, countdowns, bucket list, daily questions, mood check-ins, and relationship milestones.
- PWA install flow, notification center, theme settings, backup/export utilities, and an Android build workflow.
- Contributor onboarding, security-reporting guidance, and test/lint/build checks.

## Before each deployment

- Create a separate Supabase project for the couple, review and apply migrations in order, configure the two approved accounts, keep storage private, and validate RLS tests.
- Configure a primary profile email using `VITE_PRIMARY_USER_EMAIL` on each deployment so the two account roles remain consistent across devices.
- Configure Auth SMTP and redirect URLs for the deployment's own domain.
- Set up TURN credentials for dependable calls on restrictive mobile/NAT networks, or use a separately configured LiveKit service.
- Configure VAPID keys and provider credentials only if using web/Android push. Review and schedule cleanup/reminder Edge Functions only when required.
- Test and monitor the deployed build with two approved test accounts before inviting users.

## Open-source readiness

- [ ] Maintainer selects and adds a license. Until then, this public repository has no license and does not grant reuse or distribution rights.
- [ ] Replace remaining original-couple branding/artwork in the app shell with neutral, redistributable defaults and verify all asset licenses.
- [ ] Add integration tests for two approved users, rejected unapproved users, and privacy boundaries for each shared/private table.
- [ ] Document supported browser/Android versions and tested deployment configuration.
