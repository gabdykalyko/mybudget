# syntax = docker/dockerfile:1
# One image for budget.hokage.dev: Rails serves the API, the public pages
# (landing, privacy) and the site after sign-in (ADR 0002). No Node at build
# or run time: the site's JavaScript comes through the import map, its CSS
# from the tailwindcss-rails binary. The Expo app is built for iOS and
# Android only, outside this image.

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
