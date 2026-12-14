# frozen_string_literal: true

# Error tracking, off until SENTRY_DSN is set: no DSN, no client, no network calls.
return if ENV["SENTRY_DSN"].blank?

Sentry.init do |config|
  config.dsn = ENV.fetch("SENTRY_DSN")
  config.environment = ENV.fetch("SENTRY_ENVIRONMENT", Rails.env)

  # Which build an error came from. Coolify passes the commit as SOURCE_COMMIT
  # (a build argument the Dockerfile bakes into the image).
  release = ENV["SENTRY_RELEASE"].presence || ENV["SOURCE_COMMIT"].presence
  config.release = release if release

  # People's money lives here: no request bodies, headers, cookies, query
  # strings, user info, SQL values or job arguments go to a third party.
  # Errors and backtraces are enough to find the bug. (sentry-ruby 7 replaced
  # send_default_pii with data_collection; this is stricter than its default.)
  config.data_collection.tap do |data|
    data.user_info = false
    data.cookies = false
    data.http_headers.request = false
    data.http_headers.response = false
    data.http_bodies = []
    data.url_query_params = false
    data.database_query_data = false
    data.queues = false
    data.stack_frame_variables = false
  end

  # Errors only, no performance tracing.
  config.traces_sample_rate = nil
end
