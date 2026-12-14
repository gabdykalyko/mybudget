# Budget (repository: mybudget)

Personal finance in tenge (KZT), UI in Russian, Kazakh and English. Live at
https://budget.hokage.dev. It holds people's money data: treat every change to
auth, ownership checks, migrations and logging with that in mind.

## Stack

```
api/   Ruby 3.3 + Rails 8.1, API only. Postgres 16, Devise + devise-jwt
       (Telegram is the only sign-in), Solid Queue inside Puma,
       jsonapi-serializer, RSpec. Sentry when SENTRY_DSN is set.
web/   React 19 + TypeScript + Vite 8 + Tailwind v4 + shadcn/ui, Zustand,
       i18next (ru/kk/en). Sentry when built with VITE_SENTRY_DSN.
```

One image (root `Dockerfile`): Vite builds the SPA into Rails' `public/`, so
the web app and the API share one origin; `/api/v1` is relative.

**ADR 0001 applies** (`hokage-ops`, accepted 14.12.2026): public pages on
Rails, the product after sign-in in one Expo app (`mobile/`) for iOS, Android
and the web under `/app`, cookie session on the web and a JWT in
`expo-secure-store` on the phone. `web/` is being replaced and gets no new
screens. Why and in what order: `docs/decisions.md`.

## Where things live

| Concern | Where |
|---|---|
| API controllers | `api/app/controllers/api/v1/` |
| A record may only point at the owner's account/category | `OwnedReferences` (`validates_owned`) |
| Telegram sign-in | `Api::V1::Auth::TelegramController`, `TelegramLogin`, bot webhook `TelegramWebhookController` → `Telegram::Bot` |
| SPA fallback for client routes | `SpaController` |
| Recurring jobs | `api/config/recurring.yml` (recurring transactions daily at 01:00 UTC) |
| Queue processes | `api/config/queue.yml`; run in Puma via `SOLID_QUEUE_IN_PUMA` |
| Error tracking | `api/config/initializers/sentry.rb`, `web/src/lib/sentry.ts` |
| Web API client | `web/src/api/` |
| Translations | `web/src/locales/` |
| Decisions and their reasons | `docs/decisions.md` |

## Run

```bash
cd api && bin/setup --skip-server && bin/rails server   # API on :3000
cd web && npm install && npm run dev                    # SPA on :5173, proxies /api to :3000
```

Postgres is the local cluster (set `PGPORT` if it is not 5432).

## Test

```bash
cd api && bin/ci                      # everything CI runs except the Docker build
cd api && bundle exec rspec spec/path # one spec
```

`bin/ci` = RuboCop, Brakeman, RSpec, web lint, `tsc -b`, Vite build. CI
(`.github/workflows/ci.yml`) runs the same plus a Docker image build.

## Deploy

Merging to `main` deploys. After a green CI run on `main`, the Image workflow
(`.github/workflows/image.yml`) builds the image, pushes
`ghcr.io/gabdykalyko/mybudget:<sha>` and `:main`, and calls the Coolify deploy
API. Coolify (Docker Compose build pack, `docker-compose.yaml` with `image:` and
no `build:`) only pulls `:main` and replaces the containers; nothing is built on
the `hokage` server. The entrypoint runs `db:prepare` (migrations) and sets the
Telegram webhook. Before a risky deploy (migrations, upgrades) take a backup:
`ssh hokage /usr/local/bin/hokage-backup`. After a deploy: `ssh hokage docker
inspect` shows the commit in the `org.opencontainers.image.revision` label;
`/up` is the health check. Rollback: Actions → Image → Run workflow with the
`sha` of an earlier commit (points `:main` back at that image and deploys).

Memory: `mem_limit` 512m for `app`, 256m for `db` (in `docker-compose.yaml`).

Env vars set in Coolify: `TELEGRAM_BOT_TOKEN`, `ALLOW_SIGNUP`, `SENTRY_DSN`.
`VITE_SENTRY_DSN` is baked into the browser bundle at build time, so it is a
GitHub Actions variable (Settings → Variables), not a Coolify one. Secrets come
from Coolify's `SERVICE_*` magic variables.

## Rules

- A behaviour change comes with a spec; auth and ownership first.
- Keep ru, kk and en translations in step.
- Never put amounts, descriptions, emails or Telegram data in logs, Sentry or
  fixtures. Both Sentry clients are configured to send no request data.
- Ask first: a migration that drops or rewrites data, a new gem or npm package,
  anything in auth or the Telegram sign-in chain, a force push.
- Dependabot opens grouped weekly PRs; Ruby minor and Node major move on purpose
  (`.ruby-version`, Dockerfile and CI together).
