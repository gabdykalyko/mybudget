# frozen_string_literal: true

# Telegram posts bot updates here. The secret header proves it is Telegram.
class TelegramWebhookController < ActionController::API
  def create
    expected = Telegram::Client.webhook_secret
    given = request.headers['X-Telegram-Bot-Api-Secret-Token'].to_s
    return head :unauthorized unless Telegram::Client.configured? && ActiveSupport::SecurityUtils.secure_compare(given, expected)

    Telegram::Bot.new(params.to_unsafe_h.deep_stringify_keys).handle
    head :ok
  rescue StandardError => e
    # Answer 200 anyway: a failing update must not make Telegram retry it forever.
    Rails.logger.error("[Telegram] update failed: #{e.class}: #{e.message}")
    head :ok
  end
end
