# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin Ajax requests.

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    # Configure allowed origins via CORS_ORIGINS environment variable
    # In production, this MUST be set to your actual domains (comma-separated)
    # Example: CORS_ORIGINS=https://your-app.com,https://www.your-app.com
    #
    # In development, defaults to localhost:5173 (Vite dev server)
    default_origins = Rails.env.production? ? nil : "http://localhost:5173"
    cors_origins = ENV["CORS_ORIGINS"] || default_origins

    if cors_origins.nil?
      raise "CORS_ORIGINS environment variable must be set in production"
    end

    origins cors_origins.split(",")

    resource "*",
      headers: :any,
      methods: [ :get, :post, :put, :patch, :delete, :options, :head ],
      expose: [ "Authorization" ],
      max_age: 600
  end
end
