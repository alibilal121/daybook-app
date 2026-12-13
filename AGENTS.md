# AGENTS.md — Erydu community handoff

Read README.md and docs/public-release/INSTALLATION.md first. Erydu is an existing multi-repository educational platform, not a greenfield project. Official development has been discontinued; community forks may continue independently.

## Working rules

- Preserve existing architecture, behavior, original authored lessons, curricula, scientific numbers, questions, answers, and Arabic RTL content.
- Never reuse the former maintainer's production credentials, API keys, endpoints, user records, private contacts, payment information or internal operational settings. Use fresh local-only settings. Do not print secrets.
- Review SQL migrations, seed scripts, generated content, media and links before executing or importing them. Use disposable local databases and synthetic accounts.
- Keep auth, authorization, session handling, and access control intact.
- Respect MIT for eligible original software; books, recordings, fonts and other third-party material may have separate rights.
- Do not deploy, alter Git history, change repository visibility or delete remote data without explicit authorization.
- Report actual results and missing dependencies. Never claim a verified clean installation from the current review copy.
- Educational games are unfinished.

## Repository map

- erydu-api: Node/Express/MySQL/Socket.IO; server.js, routes/, services/, migrations/, seed/.
- daybook-web: React/Vite; src/, public/.
- daybook-admin: React/Vite; src/, Vite base /admin/.
- daybook-app: Flutter/Dart; lib/, assets/, pubspec.yaml.

Inspect package manifests and configuration before starting services. See the installation guide for local configuration, preliminary commands, and a reusable AI-agent prompt. Do not access the original production environment.
