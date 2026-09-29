# AGENTS.md — start here (humans and AI agents)

This file is the single source of truth for how to work in this repo. `CLAUDE.md` points here.

**This repo: the Flutter mobile app.** Code in `lib/` (screens in `lib/screens/`, providers for state). Keep behavior identical to the web app for the same feature. Build and test on the Mac; never commit keystores, `google-services.json` or `GoogleService-Info.plist`.

## 1. The project in one minute

**Daybook / Erydu** is a language-learning and school platform. Four repos, owner `alibilal121` on GitHub:

| Repo | What | Stack | Lives at |
|---|---|---|---|
| `erydu-api` | Backend API + Socket.IO chat | Node/Express, MySQL (`mysql2`), Jest | `https://realtime.erydu.com/api` |
| `daybook-admin` | Admin panel | React + Vite, HashRouter, base `/admin/` | `https://realtime.erydu.com/admin/` |
| `daybook-web` | Learner web app | React + Vite | `https://erydu.com` |
| `daybook-app` | Mobile app | Flutter | Android / iOS stores |

Domains: **`erydu.com`** = the learner web app only. **`realtime.erydu.com`** = admin panel + API + media only (its root redirects to `/admin/`; unknown URLs show a friendly 404). Do not add or move domains.

## 2. Server map (A2 Hosting, cPanel, user `eryducom`, SSH port 7822)

| Path on the server | What it is |
|---|---|
| `~/apps/erydu-api` | API code (git checkout, branch `main`). Runs as a cPanel Node.js app (LiteSpeed/Passenger). Config in its `.env` (never commit). |
| `~/daybook-admin` | Admin source. Built output is copied to `~/realtime.erydu.com/admin/`. |
| `~/daybook-web` | Web source. Built output is copied to `~/public_html/` (= `erydu.com`). |
| `~/public_html` | The live `erydu.com` files. |
| `~/realtime.erydu.com` | Admin, API/media helpers, `.htaccess`, `404.html`. |

## 3. Golden rules (read before doing anything)

1. **Never push to `main`.** Work on a branch, push it, open a pull request. **Only the owner merges.**
2. **Never commit secrets:** `.env`, `*.pem`, `*.key`, keystores, `google-services.json`, Firebase service-account JSON, cookies, DB dumps.
3. **Never change the live server, live database, domains, DNS or `.htaccess` unless the owner names the exact thing and says go.** Take a backup first and say where it is.
4. **Say only what you verified.** If you did not run it, say "not run".
5. Do not force-push, rewrite shared history, or delete branches you did not create.
6. Keep changes small and on topic. One purpose per branch.

## 4. Get the latest changes from GitHub

```bash
git fetch origin
git status -sb                 # clean? how far behind?
git checkout main && git pull --ff-only origin main
```
- If `git status` shows edits you did not make (the server has had hand edits), **do not overwrite them**. Save them to a branch first (section 5), then pull.
- `--ff-only` refuses to merge by accident. If it refuses, stop and ask the owner.

Shortcut: `scripts/gitsync.sh` (`gitsync status | pull | push "message"`) does the safe version of this and section 5.

## 5. Send your changes to GitHub

```bash
git checkout -b type/short-name        # e.g. fix/login-redirect, feat/agent-office, docs/agent-guide
# ...edit, then run the checks in section 7...
git add <the files you changed>        # avoid `git add -A` unless you checked `git status`
git commit -m "Short, clear summary" -m "Why, in one or two lines."
git push -u origin type/short-name
```
Then open a pull request into `main` on GitHub and describe what changed and how you checked it. On failure of a network push, retry up to 4 times (2s, 4s, 8s, 16s).

Identity on this machine must be `Ali Bilal <founder.alibilal@gmail.com>`. Check with `git config user.name user.email`.

## 6. After the owner merges: get it running

**Always back up before replacing live files, and never delete the old `assets/` of a live site.**

**Admin panel**
```bash
cd ~/daybook-admin && git checkout main && git pull --ff-only origin main
npm ci --ignore-scripts && node node_modules/vite/bin/vite.js build   # see the note below
cp -a ~/realtime.erydu.com/admin ~/admin-backup-$(date +%F-%H%M)
rm -rf ~/realtime.erydu.com/admin/assets/* && cp -a dist/. ~/realtime.erydu.com/admin/
```
**Web app (erydu.com)**
```bash
cd ~/daybook-web && git checkout main && git pull --ff-only origin main
npm ci --ignore-scripts && node node_modules/vite/bin/vite.js build
mkdir -p ~/public_html-backup-$(date +%F-%H%M)   # copy index.html, icons, top-level files into it
cp -a dist/. ~/public_html/                      # adds files, keeps .htaccess and old assets
```
**API** (back up the database first: `mysqldump`)
```bash
cd ~/apps/erydu-api && git checkout main && git pull --ff-only origin main && npm ci
# apply ONLY the new numbered files in migrations/ that the PR added; then restart the app in cPanel -> Setup Node.js App
```
**Server build quirk:** on this host `npm ci` can crash on Firebase's install script and `npm run build` can abort silently. Use `npm ci --ignore-scripts` and run vite directly as shown.

**Flutter app** is built on the owner's Mac: `flutter pub get && flutter analyze && flutter test`, then build for the store. It does not deploy to the server.

## 7. Check your work before pushing

| Repo | Run |
|---|---|
| erydu-api | `npm test` (Jest) and `node --check` on files you changed |
| daybook-admin / daybook-web | `npm ci && npm run build` (must succeed) |
| daybook-app | `flutter analyze && flutter test` |

Database changes go in a new dated file in `migrations/` (never edit an old one) and must be safe to run twice.

## 8. Auth model (do not weaken)

- Roles: `admin`, `developer`, `teacher`, `user`. The role is read from the database on every request, not trusted from the token.
- Admin API routes are behind the `admin` middleware; admin-only areas use `adminOnly`. Admin accounts with 2FA get `403 requires_2fa` until verified.
- Pending-2FA tokens are never a session. Tokens issued before `users.tokens_valid_after` are revoked.

## 9. When you are unsure

Stop and ask the owner. A short question costs less than a wrong change on a live site.
