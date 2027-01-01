# Budget (repository: mybudget)

Personal finance in tenge (KZT), UI in Russian, Kazakh and English. Live at
https://budget.hokage.dev. It holds people's money data: treat every change to
auth, ownership checks, migrations and logging with that in mind.

## Stack

```
api/   Ruby 3.3 + Rails 8.1, API only. Postgres 16, Devise + devise-jwt
       (Telegram is the only sign-in), Solid Queue inside Puma,
       jsonapi-serializer, RSpec. Sentry when SENTRY_DSN is set.
mobile/ Expo SDK 58 + Expo Router (iOS and Android only), TanStack
       Query over the generated OpenAPI client, i18next (ru/kk/en). Sentry
       when built with EXPO_PUBLIC_SENTRY_DSN.
```

Public pages (landing, privacy) are Rails ERB with Tailwind on the tokens.
One image (root `Dockerfile`): Rails only, no Node; the Expo app is built for
the phones outside it. The old web build's `/app/*` addresses answer 301 with
the site's page for the same screen.

**ADR 0002 applies** (`hokage-ops`, accepted 15.12.2026, replaces ADR 0001's
"the product in one Expo app, its web build under `/app`"): the whole website
is Rails, public pages and everything after sign-in (ERB, Turbo, Tailwind on
the tokens, a React island only where nothing else will do), with a desktop
layout and a phone layout from the same templates; the Expo app is for iOS and
Android only. Cookie session on the web, a JWT in `expo-secure-store` on the
phone. What is on the site, in the app or both: `docs/surfaces.md`; a PR that
changes a feature both have changes both sides or links a task for the other.
The migration is under way (order in `docs/decisions.md`, "ADR 0002
applies"): done. The old web build is gone; its `/app/*` addresses answer
301 with the site's pages.

## Where things live

| Concern | Where |
|---|---|
| API controllers | `api/app/controllers/api/v1/` |
| A record may only point at the owner's account/category | `OwnedReferences` (`validates_owned`) |
| Telegram sign-in (number matching: the client shows `TelegramLogin#code`, the person presses it in the bot) | `Api::V1::Auth::TelegramController`, `TelegramLogin`, bot webhook `TelegramWebhookController` → `Telegram::Bot` |
| Ending every session (cookie salt and JWT `sv` claim), 30-day cookie limit | `User#revoke_sessions!`, `SessionRevocation`, `config/initializers/session_lifetime.rb` |
| Adding expenses by voice: a key per program (`IntegrationToken`, only its SHA-256 is kept) that opens `/api/v1/import` and nothing else | `Api::V1::ImportsController`, `lib/tasks/integration_tokens.rake` |
| What may be logged (an allowlist of parameters), CSP, rate limits | `config/initializers/filter_parameter_logging.rb`, `content_security_policy.rb`, `rate_limit` in `Api::V1::BaseController` and `SiteController` |
| Public pages (landing, `/privacy`; ru, `/kk`, `/en`) | `PublicController`, `PagesController`, `app/views/pages`, `app/assets/tailwind` |
| The site after sign-in (cookie session, Turbo, Stimulus via import map) | `SiteController` and its children, `app/views/layouts/site.html.erb`, `app/javascript/controllers` |
| Site sign-in and sign-out (`/login`, `DELETE /logout`) | `SessionsController`, `telegram_login_controller.js` |
| Site pages for operations, transfers, accounts, categories | `TransactionsController` (+ `TransactionFilter`), `TransfersController`, `AccountsController`, `CategoriesController`, `FormsHelper` |
| Site analytics (server SVG charts), budgets, goals, recurring, settings | `AnalyticsController`, `ChartsHelper`, `BudgetsController`, `GoalsController`, `RecurringTransactionsController`, `SettingsController` |
| What analytics count (site and API) | `Report` (and `Overview` for the home page) |
| Texts the site shares with the app (generated: `node scripts/build-locales.mjs`) | `mobile/locales/*.json` → `api/config/locales/app.*.yml`; site-only in `site.*.yml` |
| The old web build's `/app/*` → the site's pages (301) | `api/lib/app_addresses.rb`, `api/config/routes.rb` |
| Universal links: the site's pages after sign-in and `/app/*` (`APPLE_TEAM_ID`, `ANDROID_CERT_SHA256`) | `AppLinksController` (+ `intentFilters` in `mobile/app.json`), `mobile/lib/links.ts` |
| What the app shows with no connection (one file per phone, wiped on sign-out and account change) | `mobile/lib/offlineCache.ts`, `components/OfflineBanner.tsx` |
| Daily reminder, home-screen shortcuts (phone only) | `mobile/lib/reminder.ts`, `mobile/lib/quickActions.ts` |
| Recurring jobs | `api/config/recurring.yml` (recurring transactions daily at 01:00 UTC, pruning ended sign-ins at 02:00 UTC) |
| Queue processes | `api/config/queue.yml`; run in Puma via `SOLID_QUEUE_IN_PUMA` |
| Error tracking | `api/config/initializers/sentry.rb`, `mobile/lib/sentry.ts` |
| App: screens, API client, session (Bearer token) | `mobile/app/`, `mobile/lib/client.ts`, `mobile/lib/session.ts` |
| Design tokens (one source; `node scripts/build-tokens.mjs`) | `design/tokens.json` → `mobile/lib/tokens.ts`, `api/app/assets/tailwind/tokens.css` |
| Translations | `mobile/locales/`, `api/config/locales/pages.*.yml` |
| API contract (OpenAPI, generated by `api/bin/openapi` from `spec/openapi`) | `api/swagger/openapi.yaml` |
| Decisions and their reasons | `docs/decisions.md` |

## Run

```bash
cd api && bin/setup --skip-server && bin/rails server   # API and public pages on :3000
cd api && bin/rails tailwindcss:watch                   # rebuild their CSS while editing views
cd mobile && npm install && npx expo start              # the app (iOS, Android)
```

Postgres is the local cluster (set `PGPORT` if it is not 5432).

## Test

```bash
cd api && bin/ci                      # everything CI runs except the Docker build
cd api && bundle exec rspec spec/path # one spec
```

`bin/ci` = RuboCop, Brakeman, RSpec, and the app's `tsc`, ESLint, Jest and
the tokens check. After an API change `npm run openapi` (in `mobile/`)
regenerates `mobile/lib/api/schema.d.ts`. CI (`.github/workflows/ci.yml`)
runs the same plus a Docker image build.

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
`EXPO_PUBLIC_SENTRY_DSN` is baked into the app's bundle at build time; the
image no longer builds the app, so it belongs to the phone builds (EAS), not
to Coolify or `image.yml`. Secrets come
from Coolify's `SERVICE_*` magic variables.

## Rules

- A behaviour change comes with a spec; auth and ownership first.
- Keep ru, kk and en translations in step.
- Never put amounts, descriptions, emails or Telegram data in logs, Sentry or
  fixtures. Logged parameters are an allowlist (a new field is hidden until
  added there on purpose); both Sentry clients send no request data.
- Ask first: a migration that drops or rewrites data, a new gem or npm package,
  anything in auth or the Telegram sign-in chain, a force push.
- Dependabot opens grouped weekly PRs; Ruby minor and Node major move on purpose
  (`.ruby-version`, Dockerfile and CI together).
