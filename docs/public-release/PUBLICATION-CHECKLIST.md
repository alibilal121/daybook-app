# Public release checklist

This is an initial static review, not a completed security audit.

- [ ] Scan full Git history, branches and tags for secrets; rotate exposed credentials; scrub history if needed.
- [ ] Review SQL migrations and seed data for personal records. Use fictional fixtures only.
- [ ] Verify rights for educational materials and media (170 audio files in the web inventory).
- [ ] Review private audits, operational notes, backups and original copies; remove sensitive material from public distribution and history.
- [ ] Run clean installs, lint, builds, tests and dependency audits; verify access control, upload safety, payment callbacks and chat moderation.
- [ ] Verify public demo availability and accessibility; take consent-safe screenshots.
- [ ] Review issues, PRs, wiki and branch history before changing visibility.
- [ ] Confirm rights to all MIT-licensed code and preserve third-party attribution.
- [ ] Prefer a clean-history public distribution if existing history cannot be safely released.

Initial inventory: API 1,969 files; web 2,499; mobile 1,824; admin 470. No full history scan, executed test suite or production certification is claimed.
