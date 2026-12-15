require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
# require "action_cable/engine"
# require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

require_relative "../lib/middleware/web_client"

module Api
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets middleware tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # People keep their money in Kazakhstan: "today", "this month" and a new
    # operation's date are Almaty's (STANDARDS §1). Timestamps stay UTC in
    # the database.
    config.time_zone = "Asia/Almaty"
    # config.eager_load_paths << Rails.root.join("extras")

    # Only loads a smaller set of middleware suitable for API only apps.
    # Middleware like session, flash, cookies can be added back manually.
    # Skip views, helpers and assets when generating a new resource.
    config.api_only = true

    # Required for Devise/Warden in API-only mode
    config.middleware.use ActionDispatch::Cookies
    # The web (the app's web build under /app) signs in with this session
    # (docs/decisions.md, "The web signs in with a cookie, the phone with a
    # token"): httpOnly, so no script on the page can read it; Lax, so a
    # cross-site POST does not carry it; Secure where the site is https. The
    # phone app sends a Bearer JWT and never gets a session.
    config.middleware.use ActionDispatch::Session::CookieStore,
      key: "_budget_session", httponly: true, same_site: :lax,
      secure: Rails.env.production?, expire_after: 30.days

    # The site's pages after sign-in (SiteController) say what happened with
    # a flash, and their delete and update forms send _method (Turbo and
    # button_to): two pieces of the full Rails stack this API-only app adds.
    config.middleware.use ActionDispatch::Flash
    config.middleware.insert_after ActionDispatch::Session::CookieStore, Rack::MethodOverride

    # Use Solid Queue for background job processing
    config.active_job.queue_adapter = :solid_queue

    # The Docker image puts the Expo app's web build in public/app and this
    # process serves it under /app (lib/middleware/web_client.rb). Ahead of
    # the static server, so index.html goes out with no-cache rather than as
    # a plain file. Never in tests, so a build left in public/app on a
    # developer's machine changes nothing there.
    if !Rails.env.test? && WebClient.installable?(Rails.root.join("public"))
      config.middleware.insert_before 0, WebClient, root: Rails.root.join("public")
    end
  end
end
