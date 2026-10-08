# Flutter app vs website — check-up (2026-10-09)

Website (React) is the reference. "Checked" means compared in code and covered by a test or build; nothing here was run on a phone.

| Area | Website | Flutter | Status |
|---|---|---|---|
| Side menu | Home, Library, Languages (11), School (4), Games (4), Progress (4), Daily life, Social, Messages, Account, Go Pro, Support, Settings | Same list; the phone drawer used to hide 7 items, now shows all. Languages and School use the bottom-bar icons and animation | Matches (Flutter also keeps "Widgets" under Daily life) |
| Go Pro | Normal menu row near the bottom | Same | Matches |
| Support screen | Logo, contacts, AI assistant, common questions, Arabic | Same, with 8 widget tests | Matches |
| Support AI | `/support/ask`, daily limit, FAQ fallback | Same endpoint | Live; tested against the real provider in English and Arabic |
| Settings | Phone-app order and look, full width on desktop | Reference design | Matches |
| 2-step login, phone number | Under Settings > Account | Same (removed from Profile) | Matches |
| Chat list | No floating "+" | No floating "+" (header icon) | Matches |
| Today / Home tab | Calm layout, section order, titles, footer | Same order, titles, small headings, footer | Order and wording match. The website's illustrated lesson card, coloured icon boxes and spacing are not copied |
| Continue cards | Language lesson, school lesson, continue reading | Same three, same rules | Matches by code, not seen on a phone |
| Pro price | 20,000 IQD | 20,000 IQD (grouping fixed) | Matches |
| Story covers, option pictures, unit scenes, lesson character | Yes | Yes (ported) | Matches for English A1 lessons 1-8 |
| Option audio, voice picker | Needs recorded-audio data that the API does not serve yet | Not built | Not applicable until the data exists |
| Offline mode | Not applicable | Saved copies of every main tab | Flutter only |
| Apple in-app purchase | Not applicable | Built, switched off on the server | Needs App Store Connect setup |

Not compared screen by screen: Adventure, School lessons, Marketplace, Roleplay, Radio. Their screens exist in both apps (`lib/features/adventure`, `lib/features/school`, `lib/screens/...`); only the navigation and the screens listed above were compared in detail.
