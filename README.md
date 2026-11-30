# ONLYUS

ONLYUS is an open-source couples app with public account signup and private two-member couple spaces. It combines real-time chat, voice/video calls, shared memories, journaling, and couple planning in a mobile-friendly PWA with an Android wrapper.

> **Privacy model:** every authenticated account can create one couple space or join one with a private, expiring invite. Supabase RLS enforces tenant boundaries; public signup does not make shared couple data public.

## Features

- Public email/password signup and account recovery, followed by secure invitation-only pairing with one partner.
- Private chat with media, reactions, read receipts, offline outbox, and disappearing messages.
- Voice/video calls with WebRTC and optional LiveKit/TURN configuration.
- Shared memories, albums, favorites, journal entries, notes, date planning, countdowns, and a bucket list.
- Daily conversation prompts, mood check-ins, notifications, PWA installability, and Android packaging.
- Supabase Postgres with row-level security, private storage, and database migrations.

## Quick start

1. Read [`onlyus/README.md`](onlyus/README.md) for prerequisites, environment variables, and local setup.
2. Review [`onlyus/docs/HUMAN_STEPS.md`](onlyus/docs/HUMAN_STEPS.md) before configuring Supabase, Vercel, push, calls, or Android.
3. Copy `onlyus/.env.example` to `onlyus/.env.local` and supply your own project values. Never use the original maintainer's project or credentials.
4. Apply the migrations in order to a **new Supabase project** and verify the RLS tests before inviting users.

Each deployment can host many independent couples in one Supabase project. Every couple has exactly two member accounts; membership and RLS policies isolate shared data between couples. Review the migrations and security policies before deploying or changing this model.

## Contributing

See [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`SECURITY.md`](SECURITY.md). Do not submit credentials, real user emails, personal photos, or production database exports.

## License

ONLYUS is licensed under the [MIT License](LICENSE).
