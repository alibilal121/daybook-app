# Erydu — Mobile app

![Erydu illustrated project banner](docs/public-release/banner.svg)

**Learn by doing.** Erydu brings language learning, school education and hands-on exploration into one platform.

[Live website / demo](https://erydu.com) · [Features and roadmap](docs/public-release/FEATURES-AND-ROADMAP.md) · [MIT license](LICENSE)

> Public release preparation. Features are identified in source code, not certified as fully available or tested. Some require accounts, configuration, permissions or entitlements. **Educational games need substantial further development.**

## Explore Erydu

[Full feature catalog](https://github.com/alibilal121/daybook-app/blob/main/docs/public-release/FEATURE-CATALOG.md) · [Mobile interface gallery](https://github.com/alibilal121/daybook-app/tree/main/docs/public-release/mobile-previews) · [Connected Agent Office](https://github.com/alibilal121/erydu-api/blob/main/docs/public-release/AGENT-OFFICE.md)

Erydu includes a connected agent-management subsystem with a registry of 63 configured agent roles, task and event tracking, and an OpenCode worker bridge. Configured roles are not a live-agent count. The mobile gallery contains actual Flutter widget renders with synthetic fixtures at phone dimensions, not native iOS screenshots.

## About this component

Language lessons, stories, vocabulary, audio, speaking practice, reading, progress, social tools and gamification.

**Stack:** Flutter, Dart

## Project repositories

| Component | Repository |
|---|---|
| Learner website | [daybook-web](https://github.com/alibilal121/daybook-web) |
| Mobile app | [daybook-app](https://github.com/alibilal121/daybook-app) |
| Backend API | [erydu-api](https://github.com/alibilal121/erydu-api) |
| Admin interface | [daybook-admin](https://github.com/alibilal121/daybook-admin) |

![Conceptual architecture](docs/public-release/architecture.svg)

## Mobile interface previews

| Welcome | Lesson path | Conversation practice |
|---|---|---|
| <img src="docs/public-release/mobile-previews/05-intro.png" width="220" alt="Welcome"/> | <img src="docs/public-release/mobile-previews/06-lesson-path.png" width="220" alt="Lesson path component"/> | <img src="docs/public-release/mobile-previews/04-roleplay.png" width="220" alt="Roleplay scenarios"/> |

[See all five previews](https://github.com/alibilal121/daybook-app/tree/main/docs/public-release/mobile-previews). Captured from Flutter widget tests with sample data; native iOS capture is not yet verified.

## Project handoff

The original maintainer has decided to discontinue active official development and share the eligible original code for community reuse. The live demonstration may be discontinued. The repositories are public; historical privacy cleanup and clean-install verification are not complete.

[Installation and AI-assisted setup](docs/public-release/INSTALLATION.md) · [Instructions for AI coding agents](AGENTS.md)

## Local development

Install Flutter and platform tooling; run `flutter pub get`, configure a local API and test integrations, then `flutter run`, `flutter analyze`, and `flutter test`.

Never use production credentials or learner data. These are preliminary instructions; a clean end-to-end installation has not yet been verified.

## Community opportunities (not an official development commitment)

Improve games, language and school coverage, scientific simulations, accessibility and testing. See the [roadmap](docs/public-release/FEATURES-AND-ROADMAP.md) and [publication checklist](docs/public-release/PUBLICATION-CHECKLIST.md).

## Licensing and participation

Original software is intended for free use, modification and redistribution, including commercial use, under the MIT license. Third-party content and trademarks have separate rights; see [Third-party notices](THIRD_PARTY_NOTICES.md). Hosted services and external APIs may have costs. Contributions to games, accessibility, translations, tests and documentation are welcome. Report security concerns privately to the maintainers.

**Website:** https://erydu.com
