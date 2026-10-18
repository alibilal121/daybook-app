# Flutter UI consistency audit

The final UI pass keeps the established pine palette and feature behavior. It reviews the Flutter UI sources across chat, learning, school, dashboard, profile, social, payments, marketplace, settings and supporting screens.

## Changes

- Both theme entry points and legacy controls use the existing shared color tokens. Bundled Rubik/Nunito fonts work offline. Content artwork and semantic status colors remain distinct.
- Loading placeholders share one theme-aware shimmer engine, Arabic direction and reduced-motion behavior. Contact details, forms, readers and other initial loads use content-shaped placeholders. Short and narrow layouts scroll without overflow.
- Arabic/English UI catalogs share keys and template variables. Hardcoded interface labels, purchase statuses, short relative times and profile dates follow the interface locale. User content, authored lessons and song names are preserved.
- Direct and group chat headers retain search and profile navigation. The unused export implementation and header overflow are removed. Group rename/member management live in group details, with existing role restrictions.

## Verification

The automated matrix covers 13 loading layouts in both themes at 320×568 and 568×260, Arabic at 2× text scale, shared controls in both languages, reduced motion, directionality, keyboard activation, and disabled controls. Catalog tests check offline Arabic/English startup, fallback lookup, matching placeholders and statically referenced translation keys. Existing feature tests remain part of the full suite.

This is a source review and automated layout pass; it does not claim that every authenticated/backend-dependent screen was manually visited on the device.
