# frozen_string_literal: true

require "rails_helper"

# Signing in and out on the site (SessionsController, ADR 0002). The sign-in
# itself is the API's cookie poll (spec/requests/api/v1/cookie_session_spec.rb);
# these check that the site's pages see that session, where the page sends a
# person afterwards, and that signing out ends it.
RSpec.describe "Site sign-in and sign-out", type: :request do
  let(:user) { create(:user, name: "Айгерим") }
  let(:token) { SecureRandom.alphanumeric(32) }
  let(:secret) { SecureRandom.alphanumeric(43) }

  before do
    allow(Telegram::Client).to receive_messages(configured?: true, bot_username: "hokage_budget_bot")
  end

  # The browser's way in, as the page's Stimulus controller does it: the
  # session's CSRF token, then the poll with the secret.
  def sign_in_through_telegram
    get "/api/v1/auth/csrf"
    csrf = response.parsed_body["csrf_token"]
    TelegramLogin.start!(token: token, secret: secret).update!(status: "confirmed", user: user)
    post "/api/v1/auth/telegram/#{token}/session", headers: { "X-Login-Secret" => secret, "X-CSRF-Token" => csrf }
    expect(response.parsed_body).to include("status" => "confirmed")
  end

  describe "GET /login" do
    it "draws the Telegram button with the API's sign-in endpoints, in each language" do
      { "/login" => "Войти через Telegram", "/kk/login" => "Telegram арқылы кіру", "/en/login" => "Sign in with Telegram" }.each do |path, text|
        get path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include(text)
        expect(response.body).to include('data-telegram-login-start-url-value="/api/v1/auth/telegram"')
        expect(response.body).to include('data-telegram-login-poll-url-value="/api/v1/auth/telegram/TOKEN/session"')
        expect(response.headers["X-Robots-Tag"]).to eq "noindex, nofollow"
      end
    end

    it "says Telegram is unavailable when the bot is not set up, with no button" do
      allow(Telegram::Client).to receive(:configured?).and_return(false)
      get "/login"

      expect(response.body).not_to include('data-action="telegram-login#start"')
      expect(response.body).to include("Не удалось открыть Telegram")
    end

    it "sends a signed-in person on to where they were going" do
      sign_in_through_telegram

      get "/login"
      expect(response).to redirect_to("/dashboard")

      get "/kk/login", params: { return_to: "/kk/more" }
      expect(response).to redirect_to("/kk/more")
    end

    it "never sends anyone to another site after sign-in" do
      sign_in_through_telegram

      [ "//evil.example", "https://evil.example/", "/\\evil.example", "javascript:alert(1)",
        "/\t/evil.example", "/\n/evil.example", "/\r/evil.example", "/ /evil.example" ].each do |target|
        get "/login", params: { return_to: target }
        expect(response).to redirect_to("/dashboard")
      end
    end

    # The sign-in page hands return_to to location.assign, and a browser drops
    # a tab or a newline from an address: "/\t/evil" would be "//evil".
    it "never hands the page's script another site to go to" do
      [ "/\t/evil.example", "/\n/evil.example", "//evil.example" ].each do |target|
        get "/login", params: { return_to: target }
        expect(response.body).to include('data-telegram-login-done-url-value="/dashboard"')
      end

      get "/login", params: { return_to: "/goals?x=1" }
      expect(response.body).to include('data-telegram-login-done-url-value="/goals?x=1"')
    end
  end

  describe "a page after sign-in" do
    it "sends a visitor to sign in first, and back afterwards" do
      get "/kk/dashboard"

      expect(response).to redirect_to("/kk/login?return_to=%2Fkk%2Fdashboard")
      get response.location
      expect(response.body).to include('data-telegram-login-done-url-value="/kk/dashboard"')
    end

    it "opens with the session the Telegram cookie poll set" do
      sign_in_through_telegram
      get "/dashboard"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Айгерим")
    end

    it "is not opened by the phone's Bearer token: the site has the cookie only" do
      get "/dashboard", headers: auth_headers(user)

      expect(response).to redirect_to("/login?return_to=%2Fdashboard")
    end
  end

  describe "DELETE /logout" do
    it "ends the session, so the next page asks to sign in again" do
      sign_in_through_telegram
      delete "/logout"

      expect(response).to redirect_to("/login")
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq "Вы вышли из аккаунта"

      get "/dashboard"
      expect(response).to redirect_to("/login?return_to=%2Fdashboard")
      get "/api/v1/user"
      expect(response).to have_http_status(:unauthorized)
    end

    it "keeps the language" do
      sign_in_through_telegram
      delete "/kk/logout"

      expect(response).to redirect_to("/kk/login")
    end

    context "with CSRF protection on, as in production" do
      around do |example|
        ActionController::Base.allow_forgery_protection = true
        example.run
      ensure
        ActionController::Base.allow_forgery_protection = false
      end

      it "refuses a sign-out another site's form sends without the page's token" do
        sign_in_through_telegram
        delete "/logout"

        expect(response).to have_http_status(:unprocessable_content)
        get "/dashboard"
        expect(response).to have_http_status(:ok)
      end

      it "signs out with the token the page carries" do
        sign_in_through_telegram
        get "/dashboard"
        page_token = response.body[/<meta name="csrf-token" content="([^"]+)"/, 1]
        delete "/logout", params: { authenticity_token: page_token }

        expect(response).to redirect_to("/login")
        get "/dashboard"
        expect(response).to have_http_status(:found)
      end
    end
  end
end
