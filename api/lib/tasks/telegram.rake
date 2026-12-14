# frozen_string_literal: true

namespace :telegram do
  desc "Point the bot webhook at APP_URL/telegram/webhook (run on every boot)"
  task set_webhook: :environment do
    next puts("[Telegram] TELEGRAM_BOT_TOKEN not set, skipping webhook") unless Telegram::Client.configured?

    url = "#{ENV.fetch('APP_URL', 'https://budget.hokage.dev')}/telegram/webhook"
    result = Telegram::Client.call("setWebhook", url: url, secret_token: Telegram::Client.webhook_secret,
                                                 allowed_updates: %w[message callback_query], drop_pending_updates: false)
    puts "[Telegram] webhook #{result&.dig('ok') ? 'set' : 'NOT set'}: #{url}"
  end
end
