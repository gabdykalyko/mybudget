# Decisions

Why Budget is the way it is. Each entry is the choice, what was turned down,
and the reason, so that a reason is not lost when it stops being obvious.
`CLAUDE.md` keeps the one-line rule and links here.

Add an entry when a choice is expensive to reverse or keeps being questioned.
When one is overturned, say so in the entry and point to the new one rather
than deleting it. The owner's standard for every project is `STANDARDS.md` in
`gabdykalyko/hokage-ops`; an entry here is either a decision the standard
leaves to the project or a deviation from it, with the reason.

## Clients

### ADR 0002 applies: the whole site on Rails, the app for iOS and Android only
- **Decided 2026-12-15** by the owner, for every product: ADR 0002 in
  `hokage-ops` (`docs/decisions/0002-client-architecture.md`), replacing ADR
  0001's "the product after sign-in is one Expo app, its web build under
  `/app`". The plan is `docs/research/migration-plan.md`, section "v2",
  mybudget (third after dentistry and duel, the projects do not depend on
  each other).
- **Picked**:
  - **The site is the whole product**, public pages and everything after
    sign-in: ERB, Turbo, Tailwind v4 on the design tokens, a React island only
    where nothing else will do. A real site on a computer (navigation at the
    side, wide pages, tables), the same templates on a phone with a bar at the
    bottom. Checked at 390 and 1280 px.
  - **The Expo app is built for iOS and Android only** (`platforms: ["ios",
    "android"]`). Its web build and `/app` go; old `/app/*` addresses answer
    301 with the matching site page and stay in AASA and assetlinks, so links
    already sent open the app on a phone.
  - **Both have the main scenarios**; what is only on the site and why is in
    `docs/surfaces.md` (a copy of this product's section of hokage-ops'
    `docs/surfaces.md`). A PR that changes a feature both have changes both
    sides or links a task for the other.
  - Unchanged from ADR 0001: the cookie session for the web, the JWT in
    `expo-secure-store` for the phone, the OpenAPI contract, one design token
    source, sign-in by phone number before the first App Store submission.
- **Order here** (one PR each): this record and `docs/surfaces.md`; the
  site's sign-in and its signed-in layout; the dashboard, operations,
  transfers, accounts and categories; analytics, budgets, goals, recurring
  operations, settings and deleting the account; the app's missing screens
  (goals, recurring operations, editing budgets); `/app/*` redirects; removing
  the web build. Until a site page exists, its screen under `/app` keeps
  working.
- **Replaces** the entries below marked "replaced by ADR 0002".

### The site after sign-in: Rails pages, Turbo, the cookie the API already sets
- **Decided 2026-12-15** (ADR 0002, mybudget step 2; `SiteController`,
  `SessionsController`, `app/views/layouts/site.html.erb`).
- **Picked**:
  - **Pages**: `SiteController < ActionController::Base` (the API stays on
    `ActionController::API`), ERB, Tailwind on the tokens, Turbo Drive and
    Stimulus through an import map (`turbo-rails`, `stimulus-rails`,
    `importmap-rails`, approved by the owner): no Node at build or run time.
    The API-only app adds `ActionDispatch::Flash` and `Rack::MethodOverride`
    for them.
  - **Layout**: from 1024 px a menu at the side and wide pages with tables; below
    it a bar at the top with the page's title and a bar at the bottom
    (Главная, Операции, +, Аналитика, Ещё). One template for both
    (STANDARDS §8). `noindex` on every page.
  - **Languages by path**, as the public pages: Russian bare, `/kk`, `/en`.
    The switcher keeps the page and its query.
  - **Texts**: what the app says too comes from `mobile/locales` by the same key
    (`scripts/build-locales.mjs` writes `api/config/locales/app.*.yml`, CI checks
    it is current); what only the site says is in `site.*.yml`. Plurals by
    `config/locales/plurals.rb` (Russian has four forms).
  - **Sign-in**: `/login` runs the Telegram flow in the browser against the
    API's existing endpoints (start, then the cookie poll with the page's CSRF
    token); the site's pages read the same `_budget_session` and Warden scope
    (`warden.user(:api_v1_user)`, never a JWT). `DELETE /logout` logs Warden
    out and resets the whole session. After sign-in the page goes back where
    the person was headed (`return_to`, a path of this site only). The bot,
    tokens and secrets are untouched (owner's approval, 2026-12-15).
  - **Shared rules**: the dashboard's numbers come from `Overview`, which the
    API's `/analytics/dashboard` now uses too.
  - **Until the site had a page**, its menu item opened the app's screen under
    `/app`; since step 4 every section is a site page.
- **Rejected**: a Vite bundle for Turbo and Stimulus (Node in the image for
  two libraries), a separate login endpoint for the site (the cookie poll is
  already the web's), a language kept in the session instead of the address
  (a link would not say which language it opens in).

### Money on the site: operations, transfers, accounts, categories
- **Decided 2026-12-15** (ADR 0002, mybudget step 3; `TransactionsController`,
  `TransfersController`, `AccountsController`, `CategoriesController`).
- **Picked**:
  - **The app's screens, as pages**: what each screen of the app offers (filters
    by type, period and account; the form's fields; the account and category
    sheets; the transfer) is a page with its own address, so a filtered list or
    a form can be bookmarked and the back button works. `/transactions`,
    `/transactions/new`, `/accounts` and `/categories` were the old React
    client's addresses; they are site pages now instead of a 301 to `/app`.
  - **Forms are plain Rails forms**; the model decides what is wrong and the
    form shows it next to the field in the page's language (`models.*.yml`;
    English keeps the API's words, which are the default locale's). Custom
    model errors are symbols for that. Amounts are taken as people type them
    (`12 500,50`).
  - **Filters** change the list in a Turbo Frame and the address, with only
    what is set; without JavaScript a button sends them. Pages of 30.
  - **Ownership**: every lookup goes through `current_user`, someone else's id
    is a 404, and the models refuse an account or category that is not the
    person's (`OwnedReferences`, `Transfer`). A transfer no longer compares an
    amount with someone else's balance: the refusal said whether it was enough.
  - **A category with operations stays**, and so does one whose subcategory has
    them (`Category#keep_while_used`). The API's `DELETE /categories/:id`
    used to answer 204 and delete nothing in that case; it answers 422 now.
  - **Almaty time**: `config.time_zone = "Asia/Almaty"`, so "today", a new
    operation's date and "this month" are the person's, not UTC's (between
    00:00 and 05:00 in Almaty they were yesterday). The API's analytics
    defaults follow. The recurring job names UTC and still runs at 01:00 UTC.
- **Rejected**: modal sheets as in the app (a page per form is simpler, works
  without JavaScript and keeps the back button), infinite scroll (pages keep
  the address meaningful), moving Warden after the session middleware so
  Devise's test `sign_in` lasts more than one request (auth; site specs sign in
  through the real cookie poll instead, `spec/support/site_sign_in.rb`).

### Analytics, budgets, goals, recurring operations and settings on the site
- **Decided 2026-12-15** (ADR 0002, mybudget step 4; `AnalyticsController`,
  `BudgetsController`, `GoalsController`, `RecurringTransactionsController`,
  `SettingsController`, `Report`, `ChartsHelper`).
- **Picked**:
  - **Charts are SVG drawn on the server** (`ChartsHelper`: a ring by category,
    bars for six months), not the React/Vite island plan v2 has for this page.
    **A deviation from plan v2, approved by the owner on 2026-12-15**: two
    charts that only show numbers need no JavaScript, no Node in the image and
    no chart library, and they come with the same page and its Turbo Frame.
    Each chart has a text label and its numbers beside it (a legend, a hidden
    table). On a phone the bars are drawn narrower, so the text stays readable.
  - **One count for the site and the app**: `Report` (summary, by category,
    by month, the category groups and averages the app worked out in
    `mobile/lib/analytics.ts`) serves the site and the API's `/analytics/*`;
    the API's answers are unchanged.
  - **A budget counts its current period**: the month (week, year) today is in.
    It used to count the start date's period for ever, so a monthly budget set
    in October showed October in December (the app showed that too).
  - **Budgets, goals, recurring operations get pages**, which `/app` never had;
    their texts are in `mobile/locales` (`budgets.*`, `goals.*`,
    `recurring.*`) for the app's screens in step 5. A goal is topped up from
    its page; a recurring operation is paused and resumed from the list.
  - **Settings**: the language is the address (links to the same page in
    the other language); deleting the account runs `User#erase!`, as the API's
    `DELETE /user`, then logs Warden out and resets the session.
- **Rejected**: Chart.js or another library through the import map (a
  dependency for two charts), a canvas (no text for a screen reader).

### The app's budgets, goals and recurring operations
- **Decided 2026-12-15** (ADR 0002, mybudget step 5; `mobile/app/budgets.tsx`,
  `goals.tsx`, `recurring.tsx`, `spec/openapi/{budgets,goals,recurring_transactions}_spec.rb`).
- **Picked**:
  - **Three screens pushed from settings**, next to categories, like the
    site's sidebar has them; the tab bar keeps its five tabs. Analytics links
    its budgets card to the budgets screen. Each screen lists and edits in a
    sheet, like accounts and categories: a budget (category, limit, period,
    start), a goal (name, target, saved so far, deadline or none, colour,
    icon from the site's goal icons) and its top-up, a recurring operation
    (type, amount, category, account or none, description, how often, next
    date) with pause and resume.
  - **The endpoints got their OpenAPI specs** (they had none, so the app had
    no types for them) and request specs for ownership: another person's
    budget, goal or recurring operation is not found; a budget or a recurring
    operation cannot point at another person's category or account.
  - **Goals and recurring operations send amounts as numbers**, as every
    other amount in the API; they went out as strings ("500000.0"). Nothing
    read them before these screens (the web build had no such screens).

### The Expo app is built for iOS and Android only
- **Decided 2026-12-15** (ADR 0002, mybudget step 7; `mobile/app.json`,
  `mobile/lib/session.ts`, `mobile/lib/client.ts`).
- **Picked**:
  - `platforms: ["ios", "android"]`; no `web` block and no `/app` base in
    `app.json`; `react-native-web` and `react-dom` are gone, and so is CI's
    web export.
  - The six `*.web.*` files go: the cookie and CSRF session, the browser's
    language from `?lng=`, the browser's date input and confirm dialog, the
    tab opened inside the click for Telegram, the reminder stand-in. The API
    client sends the Bearer token and never a cookie (`credentials: "omit"`).
  - **Kept**: the wide layout (`lib/layout.ts`), since the app supports the
    iPad; the API's cookie session and CSRF, which the site's sign-in uses
    (`telegram_login_controller.js`), unchanged.

### The web build's /app answers 301 with the site's pages
- **Decided 2026-12-15** (ADR 0002, mybudget step 6; `api/lib/app_addresses.rb`,
  `api/config/routes.rb`, `AppLinksController`, `mobile/lib/links.ts`).
- **Compared first**, screen by screen, the web build (`mobile/app/`) with
  the site: every screen has its page, every action its form (the list is in
  the PR). Only the daily reminder is not on the site; it was never in the
  web build either (`lib/reminder.web.ts` does nothing).
- **Picked**:
  - **`/app/*` is a 301** to the page for the same screen: `/app` →
    `/dashboard`, `/app/transaction/new` → `/transactions/new`, and so on.
    The query stays (a new income stays an income); `?lng=kk` or `en` becomes
    the locale prefix. An address the web build never had, its old bundles
    too, goes to the dashboard. Rails no longer serves the build: `WebClient`
    is gone, and the image has no Node stage and no `public/app`.
  - **Links the phone claims** are the site's pages after sign-in, in each
    language (`/transactions`, `/kk/goals/*`), plus `/app` and `/app/*` for
    links already sent. Not the landing, the policy or `/login`: a sign-in on
    the site has to finish in the browser that began it. iOS reads the list
    from `AppLinksController::PATHS`, Android from `intentFilters` in
    `mobile/app.json`; a spec keeps the two the same. The app opens each at
    its own screen; a form for one record opens its list.
  - **The landing's "open the app"** goes to `/dashboard` in the page's
    language: a visitor signs in first; a phone with the app opens the app.
  - **`EXPO_PUBLIC_SENTRY_DSN`** is no longer a build argument of the image
    (`image.yml`): nothing in it is built by Expo. The phone builds take it
    from EAS.

### ADR 0001 applies: public pages on Rails, the product in one Expo app
- **Replaced by ADR 0002 in hokage-ops** (2026-12-15) in the part "the product
  after sign-in is one Expo app, built for the web under `/app`". The public
  layer, the sessions, the contract and the tokens below still hold.
- **Decided 2026-12-14** by the owner, for every product: ADR 0001 in
  `hokage-ops` (`docs/decisions/0001-client-architecture.md`), with the plan in
  `docs/research/migration-plan.md` ("mybudget", third after duel and
  dentistry). This repository follows it from now on.
- **Picked**:
  - **Public layer on Rails**: the landing and the documents (`/privacy`),
    Russian at the bare path and Kazakh under `/kk`, ERB with Tailwind on the
    design tokens. They are what a search or a link from a messenger opens.
  - **The product after sign-in is one Expo app** in `mobile/` (Expo Router),
    built for iOS, Android and the web. The web build is static
    (`web.output: "single"`, `experiments.baseUrl: "/app"`), made by a stage of
    the image and served by Rails under `/app`: no Node process on the server.
  - **Session**: the web, including the web build under `/app`, signs in with
    the Rails session cookie (httpOnly, `Secure`, `SameSite=Lax`, CSRF). The
    phone keeps its JWT in `expo-secure-store` and sends it as Bearer. No token
    in `localStorage`.
  - **Sign-in** stays the Telegram bot only (STANDARDS §2). Sign-in by phone
    number comes later, from the owner, and is the condition for the first App
    Store submission; until then TestFlight and internal testing only.
  - **Contract**: the REST API is described in OpenAPI by rswag request specs,
    and the app's types and calls are generated from it (`openapi-typescript`,
    `openapi-fetch`, `openapi-react-query`, TanStack Query).
  - **Design tokens** have one source, `design/tokens.json`; a script writes
    them out for Rails and for the app, and CI fails when an output is stale.
  - **No Telegram Mini App**. The product's bot and links to the public pages
    are enough for a messenger.
- **Rejected** (in the ADR): the Vite SPA in `web/` next to an app (every screen
  written twice, as duel had), Expo for the public pages too (a Node server per
  product, heavier pages for search), Hotwire Native / Capacitor / a PWA
  instead of an app, and a JWT in `localStorage` on the web (any script on the
  page can read it — what `web/` does today).
- **Order here**: the app is new, so the contract comes first and the app is
  written on generated types from its first screen; then the cookie session,
  the app's screens, the web build under `/app`, the comparison with `web/` and
  its removal, the public pages, and the phone's own features (a reminder to
  enter the day's spending, quick entry from the home screen). The store
  release is a separate step and not part of this migration. Until `web/` is
  removed it stays the working client and gets no new screens.

### The API's contract is OpenAPI
- **Decided 2026-12-15** with ADR 0001 (STANDARDS §8), before the app's first
  screen.
- **Picked**: request specs in `api/spec/openapi` (rswag) describe every
  endpoint the app calls, with strict schemas (`additionalProperties: false`,
  so a field added to a response fails its spec until it is documented).
  `api/bin/openapi` writes `api/swagger/openapi.yaml`, which is committed; CI
  fails when it is stale. The app generates its types and calls from it
  (`openapi-typescript`, `openapi-fetch`, `openapi-react-query`), so no
  response type is written by hand. The behaviour stays specified in
  `spec/requests`; these specs are the shape.
- **Fixed on the way**: a budget's `amount`, `spent_amount`,
  `remaining_amount` and `progress_percentage` were decimals and went out as
  strings (`"50000.0"`), unlike every other amount; now numbers.
- **Known**: `by_period`'s `label` is English (`strftime("%B %Y")`); the app
  formats `period` in the person's language instead.
- **Rejected**: hand-written types in the client (how `web/src/types` drifted:
  `Budget.spent` that the API never sent), and GraphQL (dentistry keeps its
  own; REST is what this API is).

### Sign-in by number matching; every session can be ended
- **Decided 2026-12-16** by the owner, from the security audit of that day
  (all its findings approved for fixing); changes the confirmation step of
  "The web signs in with a cookie, the phone with a token" below.
- **Picked**:
  - **Number matching.** The sign-in start answers a two-digit `code`
    (`TelegramLogin#code`, an HMAC of the token: nothing stored). The site
    and the app show it; the bot offers it among two decoys and a «❌ Это не
    я»; a wrong code cancels the sign-in. Before, anyone who got a person to
    open a link they had started and press «✅» got that person's session.
    App builds without the code cannot sign in until updated.
  - **Ending every session**: `users.session_token` is what Devise keeps in
    the cookie session (`authenticatable_salt`) and, as a digest, the `sv`
    claim of every JWT (`SessionRevocation`). «Выйти на всех устройствах»
    (site settings, app settings, `DELETE /api/v1/user/sessions`, and a
    button in the bot's "Вход подтверждён") changes it. The migration filled
    it with Devise's old salt, so the deploy signed nobody out; JWTs from
    before carry no `sv` and stay good until the first revocation (they last
    7 days; the branch goes after 2026-12-24).
  - **A cookie session lasts 30 days from its sign-in**, not 30 days from
    its last use (`config/initializers/session_lifetime.rb`): the cookie is
    stateless, so a copied one used to work for as long as it was used.
    A plain sign-out still ends only that browser.
  - A confirmed sign-in nobody collected expires with its ten minutes;
    ended sign-ins and expired denylisted tokens are deleted daily
    (`PruneSignInsJob`). Sign-out revokes a token only after checking it.
  - **CSRF**: a signed-in cookie needs the token even with a Bearer header
    (Warden reads the session first).
- **Rejected**: a server-side session store (a gem and a write per
  request for what a salt column does), a code typed into the browser (more
  typing for the same protection), rotating the salt on every sign-out
  (signs the phone out with the browser).

### What leaves the server, and how much one address may ask
- **Decided 2026-12-16** (the same audit).
- **Picked**:
  - **Logged parameters are an allowlist** (`filter_parameter_logging.rb`):
    controller, action, ids, page and a few filters; everything else,
    amounts, descriptions, names and Telegram updates included, is
    `[FILTERED]`. Jobs and rake tasks log ids.
  - **Content-Security-Policy** on every response: this origin only, inline
    scripts only with the response's nonce (the import map's), `'unsafe-inline'`
    styles for the `style=""` bars, no framing.
  - **Rate limits** (`rate_limit`): 300 a minute per address for the API
    and for the site, sign-out and the sign-in's own calls on their own
    counters. The production cache is a memory store: one Puma process; Solid
    Cache when there are workers.
  - **Bounds**: `?months` 1..36, `?per_page` 1..100; `return_to` is a path of
    this site without control characters (a browser reads `/\t/evil` as
    `//evil`); production answers only `APP_URL`'s host; no CORS credentials
    in production.
- **Rejected**: Rack::Attack (Rails' `rate_limit` does what is needed),
  Solid Cache now (a table and a write per request for counters).

### The web signs in with a cookie, the phone with a token
- **Decided 2026-12-14** with ADR 0001 (STANDARDS §2 and §8); a change to the
  sign-in chain that the ADR itself agreed.
- **Picked**: the Telegram flow stays as it is (token in the link, secret
  with the client, the bot asks to confirm, the first poll after the
  confirmation wins; since 2026-12-16 the confirmation is the code the
  client shows, "Sign-in by number matching" above). Only the last step differs by client:
  - the phone polls `GET /api/v1/auth/telegram/:token` and gets a JWT, which it
    keeps in `expo-secure-store` and sends as Bearer;
  - the web polls `POST /api/v1/auth/telegram/:token/session` with the CSRF
    token from `GET /api/v1/auth/csrf`, and gets the Rails session cookie
    (`_budget_session`: httpOnly, `SameSite=Lax`, `Secure` in production, 30
    days from the sign-in). The session is reset on sign-in (no fixation), sign-out and account
    deletion end it.
- **CSRF**: every request signed in by the cookie needs `X-CSRF-Token`, a
  Bearer header or not (since 2026-12-16); a request with nobody in the
  session, the phone's, does not (`ApplicationController#forgery_harmless?`). The cookie poll always checks
  it, so another site cannot sign a visitor in as someone else.
- **Why**: a cookie the page's scripts cannot read cannot be stolen by XSS;
  a JWT in `localStorage` (what `web/` does) can. The phone has no such
  problem and a secure store, so it keeps the token.
- **Rejected**: one JWT for both (the ADR's reason above), and a separate
  sign-in endpoint for the web (the poll already is the point where a
  sign-in is handed over; a second kind of answer from it is smaller).
- `web/` keeps its JWT until it is removed; it gets no cookie code.

### The Expo app: one design source, the system font, the device's language
- **Decided 2026-12-15** (ADR 0001; `mobile/`, `design/tokens.json`).
- **Replaced by ADR 0002 in hokage-ops** in the parts about the web (the web
  build, the rail from 768 px, `localStorage` for the language): the app is
  for iOS and Android only. The rest holds.
- **Picked**: Expo SDK 58 with Expo Router, built for iOS, Android and the web
  (`web.output: "single"`, `baseUrl: "/app"`). Its colours, radii, spacing and
  type sizes come from `design/tokens.json` through
  `scripts/build-tokens.mjs` (`mobile/lib/tokens.ts`, committed; CI fails when
  it drifts). The theme follows the device, light or dark.
- **Data** goes through the generated client (`openapi-fetch` +
  `openapi-react-query`, TanStack Query): no response type is written by hand.
  After a change the screens refetch what it touched (`invalidateMoney`).
- **Text**: `mobile/locales/{ru,kk,en}.json`, ported from `web/`; CI checks
  that they carry the same keys and that every key the code uses exists.
  Amounts and dates are formatted in code (`lib/format.ts`), not with
  `Intl`, which Hermes and browsers disagree on for kk.
- **Font**: the system one. Nothing to ship or self-host, and Cyrillic and
  Kazakh letters are covered everywhere.
- **Icons**: the API keeps the names `web/` used (lucide's); the app maps them
  onto MaterialCommunityIcons (`components/DataIcon.tsx`), so no data
  changes.
- **Layout**: a tab bar at the bottom of a phone, a rail on the left from 768
  px (what `web/`'s sidebar was); forms open as a sheet on a phone and as a
  dialog on a wide screen.
- **Language** is kept on the device (`expo-secure-store`, `localStorage` on
  the web), not in the profile: the API has no column for it. Known
  difference from the standard; a `users.locale` column is a later,
  separate change.

### The app's web build under /app, served by Rails
- **Replaced by ADR 0002 in hokage-ops** (2026-12-15): the site is Rails, the
  web build and `/app` go once the site has every screen (see "ADR 0002
  applies"). Done in step 6: see "The web build's /app answers 301 with the
  site's pages".
- **Decided 2026-12-15** (ADR 0001; `Dockerfile`, `api/lib/middleware/web_client.rb`).
- **Picked**: the image exports the Expo app for the web (`expo export`,
  `web.output: "single"`, base `/app`) into `public/app`; Rails serves it from
  the same origin as the API, so the web build uses the session cookie and a
  relative `/api/v1`. No Node process at run time.
- **Caching**: a route of the app (`/app`, `/app/transactions`) gets
  `index.html` with `no-cache`, since each deploy points it at new bundles; the
  bundles and assets carry a hash in their names and are cached for a year.
- **Build-time values**: `EXPO_PUBLIC_SENTRY_DSN` is a GitHub Actions variable
  passed as a build argument by `image.yml`; empty leaves Sentry off in the
  app.
- **Checked in CI**: the `docker` job boots the image against a throwaway
  Postgres and asks `/up`, the app's routes and a bundle for the headers above.
- `web/` stayed until the app had everything it did; see "The old React
  client is gone".

### Public pages on Rails: the landing and the privacy policy
- **Decided 2026-12-15** (ADR 0001, STANDARDS §8; `PublicController`,
  `app/views/pages`, `config/locales/pages.*.yml`).
- **Picked**: `/` is a Rails landing and `/privacy` the policy, ERB with
  Tailwind v4 (`tailwindcss-rails`, a standalone binary, no Node) on the design
  tokens: `scripts/build-tokens.mjs` writes `api/app/assets/tailwind/tokens.css`
  next to `mobile/lib/tokens.ts`, and Tailwind's own palette is switched off.
  Propshaft serves the built stylesheet with a digest; `assets:precompile`
  runs in the image. They work without JavaScript and without an account.
- **Languages**: Russian at the bare path, Kazakh under `/kk` (STANDARDS), and
  English under `/en` because the app speaks it and the policy had an English
  text in `web/`. The policy's Russian text is the binding one, the others say
  so. `spec/i18n_pages_spec.rb` fails when the three files drift.
- **Search and previews**: `noindex` (header and meta) until `SEO_INDEXING=on`;
  OG tags with a 1200×630 image per language (`public/og`), hreflang between
  the three.
- **The app**: «Открыть приложение» goes to `/app` (`?lng=kk`/`en` from the
  other languages); the app links the policy in its own language.
- `/` was `web/`'s dashboard; it is the landing now.

### The old React client is gone; its addresses open the app
- **Decided 2026-12-15** (ADR 0001; `api/config/routes.rb`).
- **Replaced by ADR 0002 in hokage-ops** in the part "its addresses open the
  app under `/app`": they become the site's own pages again.
- **Compared first**, screen by screen, `web/src/pages` with `mobile/app`:
  every API call `web/` made, the app makes too. Sign-in by Telegram; the
  dashboard (balance, the month, recent operations, +income/+expense);
  operations with the date presets, a custom range, type and account
  filters, edit and delete; a new operation (`?type=income` kept); accounts
  with add, edit, delete and a transfer that refuses more than the balance;
  categories and subcategories with icon and colour, the default category, a
  refusal for one with operations; analytics (summary and savings rate,
  budget vs actual, by category, six months); settings (Telegram
  username, display name, language, sign out, delete account); the privacy policy (now on
  Rails). What changed on purpose: the charts are SVG instead of Recharts, a
  parent category's own operations are counted once (web/ listed it twice),
  and «Транзакции» became «Операции» everywhere.
- **Removed**: `web/`, `SpaController` and its catch-all route, the Vite stage
  of the image, the `web` CI job, the `VITE_SENTRY_DSN` build argument, the
  Dependabot entry for `/web`, the Vite origin in development CORS. With it
  goes `web/`'s JWT in `localStorage`; the web signs in with the cookie only.
- **Old addresses**: `/login`, `/register`, `/transactions`,
  `/transactions/new`, `/accounts`, `/categories`, `/analytics`, `/settings`
  answer 301 to the same screen under `/app`, with the query string. Any other
  path is a 404.
- Dependabot's open PRs for `web/` (#4–#8) are left for the owner to close.

### What the phone adds: links, a daily reminder, home-screen shortcuts
- **Changed by ADR 0002** in one part: the links claimed grow to the site's
  own addresses the app can open, `/app` and `/app/*` stay. The reminder and
  the shortcuts hold.
- **Decided 2026-12-15** (hokage-ops migration plan, mybudget step 6;
  `AppLinksController`, `mobile/app/+native-intent.tsx`, `mobile/lib/reminder.ts`,
  `mobile/lib/quickActions.ts`).
- **Links**: `/.well-known/apple-app-site-association` and `assetlinks.json`
  claim `/app` and `/app/*` for `kz.budget.app`, from `APPLE_TEAM_ID` and
  `ANDROID_CERT_SHA256` (404 until set, so links open the web build). The app
  drops the `/app` prefix (`lib/links.ts`). The landing and the policy are not
  claimed: the app has no screen for them.
- **Reminder**: a local notification repeated daily at a time picked in
  Settings (off by default; 9:00 to 22:00). No server and no push token:
  `expo-notifications` schedules it on the phone, and a tap opens a new
  expense. The choice is kept on the device like the language. Not in the web
  build.
- **Shortcuts**: a long press on the icon offers «Новый расход» and «Новый
  доход» (`expo-quick-actions`), set while signed in, in the app's language.
- **Rejected for now**: a home-screen widget (native code per platform, a
  bigger step than the shortcuts for the same quick entry); a server push
  reminder (needs device tokens and a job, and the local one does the same).
- **Not checked on a device here**: the native build needs Xcode or the
  Android SDK; `expo prebuild` writes the intent filter and associated domains
  as expected.

### A key of its own for adding expenses by voice
- **Decided 2026-12-29** (`IntegrationToken`, `Api::V1::ImportsController`).
  The owner's watch hears "coffee 1500", the voice server on the owner's
  computer understands it, and the expense has to reach Budget without a
  person signing in through Telegram each time.
- **Picked**: a key for one program and one person. It opens `/api/v1/import`
  only: names of accounts and expense categories, the sum of today's expenses,
  adding an expense, taking back one it added within 10 minutes. No balances,
  other history, income or account settings. For its own expenses of the last 30
  days it also sees the category they have now (no sums), so that a correction
  made on the site teaches the watch. It is made on the owner's computer; the
  database has its SHA-256, so neither a dump nor a log holds a usable key.
- **Safe to retry**: each expense carries a key of its own
  (`transactions.import_key`, unique per person), so a lost answer never ends
  in a second expense.
- **Turned down**: a JWT for the server (a full session: reads and deletes
  everything, and dies in 7 days); a shared secret in Coolify (names nobody,
  revoked only by a deploy); writing to the database directly.
- **Signing out everywhere does not stop the key**: it is no session, and the
  watch would go silent without a word. `bin/rails integration_tokens:list`
  and `integration_tokens:revoke[id]` do. A page in Settings comes when a
  second person needs a key.
- **Tenge only**, as everywhere here: another currency is converted by the
  sender, which keeps the original sum in the description.

## Defaults for a new operation and a new person

### A new operation on the site starts on an account
- **Decided 2026-12-30** (site audit: "no account" by default left balances
  unchanged without a word).
- **Picked**: the account of the latest operation that had one, else the only
  account, else cash. "No account" stays as the last choice. Only the site's
  form: the API takes what it is sent, old operations are left as they are.

### Default categories and accounts are in the person's language
- **Decided 2026-12-30**.
- **Picked**: the language of the sign-in page (`telegram_logins.locale`, sent
  by the site), else Telegram's `language_code`, else Russian. Applied once, at
  creation; what exists is not renamed.

## Deploy

### One image from GitHub Actions, run by Coolify; Render is gone
- **Decided 2026-12-14** (STANDARDS §3; `.github/workflows/image.yml`).
- **Picked**: CI builds the image on a green `main`, pushes it to GHCR and asks
  Coolify to deploy; the server only pulls. Build-time values (`EXPO_PUBLIC_*`,
  earlier `VITE_*`) are GitHub Actions variables, not Coolify ones.
- **Removed 2026-12-15**: `api/render.yaml` (the Render account is deleted) and
  `api/Dockerfile`, the unused Rails template; the root `Dockerfile` is the
  only image.

## Balances under concurrent operations
- **Decided 2026-12-30**: operations arriving at once lost balance changes.
- **Picked**: the database adds (`Account.move_balances!`, in account id
  order); an edit or delete locks its row and undoes what the row says; a
  transfer holds both accounts while it checks the money; the recurring job
  holds its row. `spec/models/concurrent_balances_spec.rb` runs it on real
  parallel connections.
- **Not done**: existing balances are not recalculated. A balance includes what
  was typed in by hand, which is not recorded, so the data cannot say which one
  drifted.
