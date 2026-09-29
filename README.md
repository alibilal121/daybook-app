# daybook-app

The Daybook mobile app (Flutter) for Android and iOS. Built and tested on the owner's Mac; it does not deploy to the server.

## Git: how to get and send changes (AI agents and humans: read this first)

**Before you run any `git pull`, `git push`, `git merge` or deploy, follow this section.** The full guide is [`AGENTS.md`](AGENTS.md).

### The rules
1. **Never push to `main`.** Always work on a branch and open a pull request. Only the owner (`alibilal121`) merges.
2. **Never commit secrets:** `.env`, `*.pem`, `*.key`, keystores, `google-services.json`, Firebase service-account JSON, cookies, database dumps.
3. **Never force-push**, rewrite shared history, or delete branches you did not create.
4. **Do not change the live server, live database, domains or `.htaccess`** unless the owner names the exact thing and says go. Back up first.
5. **Say only what you verified.** If you did not run it, say "not run".
6. If unsure, stop and ask the owner.

### Get the latest changes (pull)
```bash
git fetch origin
git status -sb                        # if it lists edits you did not make, do NOT overwrite them
git checkout main && git pull --ff-only origin main
```
`--ff-only` refuses to merge by accident. If it refuses, stop and ask.

### Send your changes (push)
```bash
git checkout -b type/short-name       # fix/…, feat/…, docs/…, chore/…
git add <the files you changed>       # check `git status` first; never add secrets
git commit -m "Short, clear summary"
git push -u origin type/short-name    # on a network error retry up to 4 times: 2s, 4s, 8s, 16s
```
Then open a **pull request into `main`** on GitHub and say what changed and how you checked it. Do not merge it yourself unless the owner tells you to.

### Identity
`git config user.name` must be `Ali Bilal` and `git config user.email` must be `founder.alibilal@gmail.com`.

Shortcut helper (API repo): `scripts/gitsync.sh` — `gitsync status | pull | push "message"`.

## Run and check

```bash
flutter pub get
flutter analyze
flutter test
```

## More

- [`AGENTS.md`](AGENTS.md): project map, server map, deploy steps, auth model.
- Owner: `alibilal121`. Live sites: `https://erydu.com` (learners), `https://realtime.erydu.com/admin/` (admin), `https://realtime.erydu.com/api` (API).
