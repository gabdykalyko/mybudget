# frozen_string_literal: true

# Signs in on the site the way a browser does (the Telegram sign-in's cookie
# poll, app/javascript/controllers/telegram_login_controller.js), so the
# session cookie lasts across requests. Devise's sign_in helper lasts one
# request here: Warden sits ahead of the cookie session in this API app's
# middleware.
module SiteSignIn
  def sign_in_on_site(user)
    allow(Telegram::Client).to receive(:configured?).and_return(true)
    token = SecureRandom.alphanumeric(32)
    secret = SecureRandom.alphanumeric(43)
    get "/api/v1/auth/csrf"
    csrf = response.parsed_body["csrf_token"]
    TelegramLogin.start!(token: token, secret: secret).update!(status: "confirmed", user: user)
    post "/api/v1/auth/telegram/#{token}/session", headers: { "X-Login-Secret" => secret, "X-CSRF-Token" => csrf }
    raise "site sign-in failed: #{response.body}" unless response.parsed_body["status"] == "confirmed"
  end
end

RSpec.configure do |config|
  config.include SiteSignIn, type: :request
end
