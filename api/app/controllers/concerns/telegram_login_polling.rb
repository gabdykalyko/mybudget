# frozen_string_literal: true

# Shared by login and account linking: start a TelegramLogin from browser-made token/secret,
# and describe the device in words the bot can show ("Chrome на Windows").
module TelegramLoginPolling
  extend ActiveSupport::Concern

  private

  def start_telegram_login(purpose:, user: nil)
    return render(json: { errors: ['Telegram не настроен'] }, status: :service_unavailable) unless Telegram::Client.configured?

    login = TelegramLogin.start!(token: params.require(:token), secret: params.require(:secret),
                                 purpose: purpose, user: user, client_info: device_summary)
    render json: { url: "https://t.me/#{Telegram::Client.bot_username}?start=#{purpose}_#{login.token}",
                   expires_in: TelegramLogin::TTL.to_i }, status: :created
  rescue ActiveRecord::RecordInvalid, ArgumentError
    render json: { errors: ['Некорректный запрос'] }, status: :unprocessable_entity
  end

  def device_summary
    ua = request.user_agent.to_s
    browser = ua[/Edg|OPR|YaBrowser|Firefox|Chrome|Safari/]
    browser = { 'Edg' => 'Edge', 'OPR' => 'Opera', 'YaBrowser' => 'Яндекс Браузер' }.fetch(browser, browser)
    os = ua[/iPhone|iPad|Android|Windows|Mac OS X|Linux/]
    os = { 'Mac OS X' => 'macOS' }.fetch(os, os)
    [browser, os].compact.join(' на ').presence
  end
end
