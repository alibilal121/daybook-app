# Erydu — installation and AI-assisted adoption

Erydu is an educational platform shared for community reuse after the original maintainer's decision to discontinue active development. This is a source handoff, not a hosted-service commitment or a guarantee of a ready-to-run distribution.

## 1. Components

| Repository | Role | Stack |
| --- | --- | --- |
| [erydu-api](https://github.com/alibilal121/erydu-api) | API, data model, learning and realtime services | Node.js / Express / MySQL / Socket.IO |
| [daybook-web](https://github.com/alibilal121/daybook-web) | Learner interface | React / Vite |
| [daybook-admin](https://github.com/alibilal121/daybook-admin) | Administration | React / Vite |
| [daybook-app](https://github.com/alibilal121/daybook-app) | Mobile interface | Flutter / Dart |

Project demonstration: https://erydu.com (the hosted site may be discontinued). Original software is intended for MIT distribution; review THIRD_PARTY_NOTICES.md and asset rights. Games are unfinished.

## 2. Independent local setup

These steps describe the checked-in project structure. They are preliminary, not a verified clean installation. Use a clean, approved release snapshot when available; the original private repositories must not be made public merely to provide clone access.

1. Install Git, Node.js 22, npm, MySQL, and Flutter (the reviewed mobile version used Flutter 3.47.7 / Dart 3.13.5). Native mobile development additionally needs its platform SDKs.
2. Clone the four approved repositories into sibling directories once public access is enabled.
3. Create a new local MySQL database and a dedicated, minimally privileged local user. Do not import production user records.
4. In erydu-api, run `npm ci`, copy `.env.example` to `.env`, and set local DB_HOST, DB_USER, DB_PASSWORD, DB_NAME, PORT, JWT_SECRET, and KEY_ENCRYPTION_SECRET. Generate new local secrets; never commit .env. Set APP_URL and any origin allowlists to your own frontend addresses. External integrations are optional or may need independent setup.
5. Review migrations/000_baseline_schema.sql, migrations/, seed/school/, and scripts/migrate.js before importing. The original migration runner applies top-level SQL migrations in filename order. Even its --status option creates a migration tracking table, so only use a disposable local database. Some migrations are incremental; do not assume all are safe or mutually compatible. A clean approved migration sequence and full live curriculum export are not yet verified. Never run on the original database.
6. Start the API using `npm run dev` (or `npm start`). Its original fallback port is 8080; explicitly set PORT=8080 if using this example.
7. In daybook-web, run `npm ci`. Configure local API and socket origins (VITE_API_URL=http://127.0.0.1:8080/api, VITE_SOCKET_URL=http://127.0.0.1:8080, VITE_MEDIA_URL=http://127.0.0.1:8080). Review all hard-coded service references, then run `npm run dev -- --port 3100`. Original Vite default: 3100.
8. In daybook-admin, run `npm ci`. Its original Vite base is /admin/ and port is 3000. Set local API endpoints in src/api/client.js, src/api/marketplace.js, src/api/agentOffice.js and browser session handling as needed; do not assume VITE_API_URL is honored everywhere. Run `npm run dev -- --port 3000`. Create a synthetic local administrator by a reviewed local-only provisioning method, not an original production account.
9. In daybook-app, run `flutter pub get`. The mobile-config-isolation review branch supports `flutter run -d chrome --dart-define=ERYDU_API_ORIGIN=http://127.0.0.1:8080 --dart-define=ERYDU_WEBSITE_ORIGIN=http://127.0.0.1:3100`. Its push service is disabled by default. Native devices need a reachable development host and platform-specific setup.
10. Confirm that local API routes, CORS, static media, learner content and administration work independently. Enable payments, OAuth, AI, email, messaging or push only with your own configuration. Never use the original hosted integrations.

No new builds are required for the maintainer's source handoff. Operators may perform their own validation.

## 3. AI-assisted installation

Open the sibling repositories together in an AI-enabled development environment (such as Codex, Cursor, Claude Code or another agent with authorized local filesystem and terminal access). Ask it to read AGENTS.md, package manifests, README, configuration templates, schema and routes before changing anything.

Copy this prompt:

```text
Act as a careful maintainer of the existing Erydu platform. Inspect all four
local repositories and their AGENTS.md, README, package manifests, API routes,
database schema and curriculum seeds. Produce a concrete installation plan for
this machine. Use only a disposable local database, independent local secrets,
and local service URLs. Preserve all original educational content, including
Iraqi sixth-preparatory science, questions, answers, scientific numbers, Arabic
RTL text and language lessons. Keep existing architecture and features.
Identify missing files, migration dependencies and third-party rights; do not
invent them or silently replace content. Do not access the original production
site, credentials, personal data or payment accounts. Ask before running
destructive commands, changing remote settings, or enabling external services.
Report actual results, blockers and changes, and document how to reproduce them.
```

AI-generated changes must remain inspectable. Never paste credentials into a model prompt. A model cannot reconstruct missing original data from documentation.

## 4. Release limits

The original project is no longer intended for active official development. Community maintainers may adapt the approved source under its license. The public-ready snapshot, full education-only database export, third-party asset clearance and independent installation remain incomplete at this review stage. Do not infer completion from earlier component test results.
