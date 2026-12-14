# syntax = docker/dockerfile:1
# One image for budget.hokage.dev: Rails serves the API, the public pages
# (landing, privacy), the old React app from public/ and the Expo app's web
# build from public/app, all from one origin (no CORS in practice, /api/v1 is
# relative, and the app signs in with the session cookie).

FROM node:24-alpine AS web
WORKDIR /web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY web/ ./
ENV VITE_API_URL=/api/v1
# Browser error tracking: Vite bakes these in at build time, so they are build
# arguments (passed by docker-compose.yaml). An empty DSN builds Sentry out.
ARG VITE_SENTRY_DSN=""
ARG SOURCE_COMMIT=""
ENV VITE_SENTRY_DSN=$VITE_SENTRY_DSN VITE_SENTRY_RELEASE=$SOURCE_COMMIT
RUN npm run build

# The Expo app in mobile/, exported as static files (`web.output: "single"`,
# `experiments.baseUrl: "/app"` in mobile/app.json): no Node server at run time.
# EXPO_PUBLIC_* values are baked in here, so the DSN is a build argument (the
# GitHub variable EXPO_PUBLIC_SENTRY_DSN in image.yml); empty leaves Sentry off.
FROM node:24-slim AS app
WORKDIR /mobile
ENV CI=1 EXPO_NO_TELEMETRY=1 EXPO_PUBLIC_API_URL=/api/v1
COPY mobile/package.json mobile/package-lock.json ./
RUN npm ci
COPY mobile/ ./
ARG EXPO_PUBLIC_SENTRY_DSN=""
ARG SOURCE_COMMIT=""
ENV EXPO_PUBLIC_SENTRY_DSN=$EXPO_PUBLIC_SENTRY_DSN EXPO_PUBLIC_SENTRY_RELEASE=$SOURCE_COMMIT
RUN npx expo export --platform web --output-dir dist

FROM docker.io/library/ruby:3.3.14-slim AS base
WORKDIR /rails
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y curl libjemalloc2 postgresql-client && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
ENV RAILS_ENV="production" \
    BUNDLE_DEPLOYMENT="1" \
    BUNDLE_PATH="/usr/local/bundle" \
    BUNDLE_WITHOUT="development:test"

FROM base AS build
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y build-essential git libpq-dev libyaml-dev pkg-config && \
    rm -rf /var/lib/apt/lists /var/cache/apt/archives
COPY api/Gemfile api/Gemfile.lock api/.ruby-version ./
RUN bundle install && \
    rm -rf ~/.bundle/ "${BUNDLE_PATH}"/ruby/*/cache "${BUNDLE_PATH}"/ruby/*/bundler/gems/*/.git && \
    bundle exec bootsnap precompile --gemfile
COPY api/ ./
RUN bundle exec bootsnap precompile app/ lib/
# The public pages' stylesheet (Tailwind on the design tokens, built by the
# tailwindcss-rails binary) and their images, digested into public/assets.
# No database and no real secrets at this step; production refuses to boot
# without CORS_ORIGINS, so it gets a placeholder here only.
RUN SECRET_KEY_BASE_DUMMY=1 CORS_ORIGINS=http://localhost ./bin/rails assets:precompile

FROM base
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails
COPY --from=web /web/dist /rails/public
# The app's web build, served under /app (lib/middleware/web_client.rb).
COPY --from=app /mobile/dist /rails/public/app
RUN groupadd --system --gid 1000 rails && \
    useradd rails --uid 1000 --gid 1000 --create-home --shell /bin/bash && \
    chown -R rails:rails db log tmp
USER 1000:1000
ENV SOLID_QUEUE_IN_PUMA=1
# The commit this image was built from, for Sentry's releases. Coolify passes it
# as a build argument. Last, so a new commit does not invalidate the layers above.
ARG SOURCE_COMMIT=""
ENV SOURCE_COMMIT=$SOURCE_COMMIT
ENTRYPOINT ["/rails/bin/docker-entrypoint"]
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s CMD curl -fs http://localhost:3000/up || exit 1
CMD ["./bin/rails", "server", "-b", "0.0.0.0"]
