# syntax = docker/dockerfile:1
# One image for budget.hokage.dev: the React app is built and served by Rails from public/,
# so the web app and the API share one origin (no CORS in practice, /api/v1 is relative).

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

FROM base
COPY --from=build "${BUNDLE_PATH}" "${BUNDLE_PATH}"
COPY --from=build /rails /rails
COPY --from=web /web/dist /rails/public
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
