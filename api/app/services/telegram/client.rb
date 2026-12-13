# frozen_string_literal: true

require 'net/http'

module Telegram
  # Minimal Bot API client: just the calls this app needs.
  class Client
    API = 'https://api.telegram.org'

    def self.configured?
      token.present?
    end

    def self.token
      ENV['TELEGRAM_BOT_TOKEN']
    end

    # The bot's @username, for t.me links. Asked once per process.
    def self.bot_username
      @bot_username ||= call('getMe')&.dig('result', 'username')
    end

    # Secret Telegram echoes in a header on every webhook call, so nobody else can post to it.
    # Derived from secret_key_base so there is no extra variable to manage.
    def self.webhook_secret
      OpenSSL::HMAC.hexdigest('SHA256', Rails.application.secret_key_base, 'telegram-webhook')
    end

    def self.call(method, params = {})
      return unless configured?

      uri = URI("#{API}/bot#{token}/#{method}")
      response = Net::HTTP.post(uri, params.to_json, 'Content-Type' => 'application/json')
      body = JSON.parse(response.body)
      Rails.logger.warn("[Telegram] #{method} failed: #{body['description']}") unless body['ok']
      body
    rescue StandardError => e
      # Never log the URI: it contains the token.
      Rails.logger.error("[Telegram] #{method} error: #{e.class}")
      nil
    end
  end
end
