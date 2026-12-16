require "active_support/core_ext/integer/time"

Rails.application.configure do
  # Settings specified here will take precedence over those in config/application.rb.

  # Code is not reloaded between requests.
  config.enable_reloading = false

  # Eager load code on boot for better performance and memory savings (ignored by Rake tasks).
  config.eager_load = true

  # Full error reports are disabled.
  config.consider_all_requests_local = false

  # No far-future cache header for public/: it also serves the SPA's index.html
  # at "/", which must be re-fetched after every deploy.

  # Enable serving of images, stylesheets, and JavaScripts from an asset server.
  # config.asset_host = "http://assets.example.com"

  # Assume all access to the app is happening through a SSL-terminating reverse proxy.
  config.assume_ssl = true

  # Force all access to the app over SSL, use Strict-Transport-Security, and use secure cookies.
  config.force_ssl = true

  # Skip http-to-https redirect for the default health check endpoint.
  config.ssl_options = { redirect: { exclude: ->(request) { request.path == "/up" } } }

  # Log to STDOUT with the current request id as a default log tag.
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)

  # Change to "debug" to log everything (including potentially personally-identifiable information!)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")

  # Prevent health checks from clogging up the logs.
  config.silence_healthcheck_path = "/up"

  # Don't log any deprecations.
  config.active_support.report_deprecations = false

  # The cache holds nothing but rate-limit counters (rate_limit in the
  # controllers). One Puma process serves every request (config/puma.rb, no
  # workers), so a memory store counts them all, atomically, without a write
  # to Postgres per request; a deploy starts the counts afresh, which only
  # forgives a minute or two. With Puma workers each would count on its own:
  # move to Solid Cache then.
  config.cache_store = :memory_store, { size: 16 * 1024 * 1024 } # 16 MB

  # Replace the default in-process and non-durable queuing backend for Active Job.
  # config.active_job.queue_adapter = :resque

  # Ignore bad email addresses and do not raise email delivery errors.
  # Set this to true and configure the email server for immediate delivery to raise delivery errors.
  # config.action_mailer.raise_delivery_errors = false

  # Links in mailer templates (none are sent today: Telegram is the only sign-in).
  config.action_mailer.default_url_options = { host: URI(ENV.fetch("APP_URL", "https://budget.hokage.dev")).host }

  # Specify outgoing SMTP server. Remember to add smtp/* credentials via rails credentials:edit.
  # config.action_mailer.smtp_settings = {
  #   user_name: Rails.application.credentials.dig(:smtp, :user_name),
  #   password: Rails.application.credentials.dig(:smtp, :password),
  #   address: "smtp.example.com",
  #   port: 587,
  #   authentication: :plain
  # }

  # Enable locale fallbacks for I18n (makes lookups for any locale fall back to
  # the I18n.default_locale when a translation cannot be found).
  config.i18n.fallbacks = true

  # Do not dump schema after migrations.
  config.active_record.dump_schema_after_migration = false

  # Only use :id for inspections in production.
  config.active_record.attributes_for_inspect = [ :id ]

  # Only the site's own host (APP_URL): absolute links (canonical, hreflang,
  # redirects) are built from the Host header, which must not be someone
  # else's. The container's health check asks localhost:3000/up.
  config.hosts = [ URI(ENV.fetch("APP_URL", "https://budget.hokage.dev")).host ]
  config.host_authorization = { exclude: ->(request) { request.path == "/up" } }
end
