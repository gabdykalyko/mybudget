# frozen_string_literal: true

# Be sure to restart your server when you modify this file.

# Avoid CORS issues when API is called from the frontend app.
# Handle Cross-Origin Resource Sharing (CORS) in order to accept cross-origin Ajax requests.

Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    # In development, allow all origins for convenience
    # In production, you MUST replace this with your actual domains:
    # origins 'https://your-app.com', 'https://www.your-app.com'
    #
    # For Expo/React Native apps, you may need to add:
    # - Your production web domain
    # - 'exp://*' for Expo Go
    # - Your custom app scheme
    origins ENV.fetch('CORS_ORIGINS', '*').split(',')

    resource '*',
      headers: :any,
      methods: [:get, :post, :put, :patch, :delete, :options, :head],
      expose: ['Authorization'],
      max_age: 600
  end
end
