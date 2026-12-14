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

### ADR 0001 applies: public pages on Rails, the product in one Expo app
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

## Deploy

### One image from GitHub Actions, run by Coolify; Render is gone
- **Decided 2026-12-14** (STANDARDS §3; `.github/workflows/image.yml`).
- **Picked**: CI builds the image on a green `main`, pushes it to GHCR and asks
  Coolify to deploy; the server only pulls. Build-time values (`VITE_*`, later
  `EXPO_PUBLIC_*`) are GitHub Actions variables, not Coolify ones.
- **Removed 2026-12-15**: `api/render.yaml` (the Render account is deleted) and
  `api/Dockerfile`, the unused Rails template; the root `Dockerfile` is the
  only image.
