# Erydu — feature catalog

A source-based navigation guide to the original platform. Features below correspond to implemented source modules; this is not a certification of live service availability or completeness.

| Area | Features represented in source | Entry point |
|---|---|---|
| Daily dashboard | Daily goals, streaks, progress, personalized widgets, work, health and ledger views | [Dashboard](../../lib/screens/dashboard/dashboard_screen.dart) |
| Languages | Course selection, structured units and lesson paths, vocabulary, flashcards, matching and word order | [Learning screens](../../lib/screens/learning) |
| Reading and audio | Stories, story reader, guidebooks, radio, audio learning clips and Hear It | [Reading and listening](../../lib/screens/learning), [Hear It](../../lib/features/hear_it) |
| Speaking and conversation | Speaking prompts, recordings and review; roleplay scenarios and chat | [Speaking screens](../../lib/screens/learning), [Roleplay](../../lib/screens/practice) |
| School education | Iraqi school curriculum, subjects, lessons, mastery tracking, assessment history, mock exams, review and downloads | [School screens](../../lib/features/school/screens) |
| Books and library | Book marketplace, teacher profiles, categories, wishlists, bundles, book reader, audio and reading progress | [Marketplace](../../lib/screens/marketplace), [Library](../../lib/screens/library) |
| Social and communication | Chat, groups, search, starred messages, friends, requests, community feed and notifications | [Chat](../../lib/screens/chat), [Social](../../lib/screens/social) |
| Rewards | Achievements, leaderboards, leagues, quests, gems, challenges and wagers | [Gamification](../../lib/screens/gamification) |
| Experimental adventure | Avatar selection and customization, quests, maps, gate challenges, inventory, passport and game worlds | [Adventure](../../lib/features/adventure) |
| Account and settings | Sign-in, registration, onboarding, language settings, security and two-factor authentication | [Authentication](../../lib/screens/auth), [Settings](../../lib/screens/settings) |
| Administration and connected agents | Agent registry, task assignment, worker bridge, activity monitoring, lesson feedback and human review | [Agent Office guide](https://github.com/alibilal121/erydu-api/blob/main/docs/public-release/AGENT-OFFICE.md) |

The web application also contains interactive learning tools, school lesson layouts, and experimental game engines. See the [web repository](https://github.com/alibilal121/daybook-web) for its component-specific coverage.

## Mobile gallery

[View phone-sized Flutter interface previews](mobile-previews/README.md). These are local widget captures with synthetic fixtures, not native iOS screenshots. The experimental games require further development; availability of AI, audio, payments and other integrations depends on independent configuration and credentials.

## For AI developers

Read [AGENTS.md](../../AGENTS.md), the [installation guide](INSTALLATION.md) and the Agent Office guide before working with the project. Use an independent test environment and never reuse private accounts or learner data.
