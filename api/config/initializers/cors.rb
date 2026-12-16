# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin Ajax requests.

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    # Production is one origin (the API, the public pages and the site) and
    # names it in CORS_ORIGINS. Development: the Expo app's web
    # target on Metro (:8081), which calls the API on :3000.
    default_origins = Rails.env.production? ? nil : "http://localhost:8081"
    cors_origins = ENV["CORS_ORIGINS"] || default_origins

    if cors_origins.nil?
      raise "CORS_ORIGINS environment variable must be set in production"
    end

    origins cors_origins.split(",")

    resource "*",
      headers: :any,
      methods: [ :get, :post, :put, :patch, :delete, :options, :head ],
      expose: [ "Authorization" ],
      # Never with cookies in production: the site is one origin and needs no
      # CORS for them, and the phone sends a Bearer token. Were CORS_ORIGINS
      # ever to name another origin by mistake, its pages still could not act
      # with a visitor's session. Development keeps it for a client on
      # another port.
      credentials: !Rails.env.production?,
      max_age: 600
  end
end
