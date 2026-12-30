# frozen_string_literal: true

require "swagger_helper"

# Signing in through the Telegram bot, as the app does it. The flow and its
# guarantees (one session per confirmation, a wrong secret looks like an
# unknown token) are specified in spec/requests/api/v1/telegram_login_spec.rb.
RSpec.describe "Auth", type: :request do
  let(:login_token) { SecureRandom.alphanumeric(32) }
  let(:login_secret) { SecureRandom.alphanumeric(43) }

  before do
    allow(Telegram::Client).to receive(:configured?).and_return(true)
    allow(Telegram::Client).to receive(:bot_username).and_return("hokage_budget_bot")
  end

  path "/auth/telegram/status" do
    get "Whether the Telegram button can work" do
      tags "Auth"
      operationId "telegramStatus"
      produces "application/json"
      security []

      response "200", "the bot, when there is one" do
        schema "$ref" => "#/components/schemas/TelegramStatus"
        run_test!
      end
    end
  end

  path "/auth/telegram" do
    post "Start a sign-in" do
      tags "Auth"
      operationId "startTelegramLogin"
      description "The client makes `token` (it goes into the t.me link) and `secret` (it stays with the " \
                  "client), then opens the returned link and polls."
      consumes "application/json"
      produces "application/json"
      security []
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: {
          token: { type: :string, pattern: "^[A-Za-z0-9_-]{32}$" },
          secret: { type: :string, minLength: 32 },
          locale: { type: :string, enum: %w[ru kk en], description: "the client's language: a new account starts in it" }
        },
        required: %w[token secret]
      }

      response "201", "the link to the bot" do
        schema "$ref" => "#/components/schemas/TelegramStart"
        let(:body) { { token: login_token, secret: login_secret } }
        run_test!
      end

      response "422", "a token or secret of the wrong shape" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { token: "short", secret: login_secret } }
        run_test!
      end
    end
  end

  path "/auth/telegram/{token}" do
    get "Poll a sign-in" do
      tags "Auth"
      operationId "pollTelegramLogin"
      description "pending → 200; confirmed → 200 with the JWT and the user, once; rejected, expired, " \
                  "unknown or a wrong secret → 410."
      produces "application/json"
      security []
      parameter name: :token, in: :path, schema: { type: :string }
      parameter name: "X-Login-Secret", in: :header, schema: { type: :string }, required: true

      let(:token) { login_token }
      let(:"X-Login-Secret") { login_secret }
      before { TelegramLogin.start!(token: login_token, secret: login_secret) }

      response "200", "still waiting, or confirmed" do
        schema "$ref" => "#/components/schemas/TelegramPoll"

        context "when confirmed" do
          before do
            TelegramLogin.find_by(token: login_token).update!(status: "confirmed", user: create(:user))
          end

          run_test! do
            body = JSON.parse(response.body)
            expect(body["status"]).to eq "confirmed"
            expect(body["token"]).to be_present
          end
        end
      end

      response "410", "over: rejected, expired, or not this client's" do
        schema "$ref" => "#/components/schemas/TelegramPoll"
        let(:"X-Login-Secret") { "not-the-secret" }
        run_test!
      end
    end
  end

  path "/auth/telegram/{token}/session" do
    post "Poll a sign-in from the web" do
      tags "Auth"
      operationId "pollTelegramSession"
      description "The same answers as the phone's poll, but confirmed signs the browser in with the " \
                  "httpOnly session cookie and returns the new session's CSRF token instead of a JWT. " \
                  "Needs the CSRF token of the session it replaces (GET /auth/csrf)."
      produces "application/json"
      security []
      parameter name: :token, in: :path, schema: { type: :string }
      parameter name: "X-Login-Secret", in: :header, schema: { type: :string }, required: true
      parameter name: "X-CSRF-Token", in: :header, schema: { type: :string }, required: true

      let(:token) { login_token }
      let(:"X-Login-Secret") { login_secret }
      let(:"X-CSRF-Token") do
        get "/api/v1/auth/csrf"
        JSON.parse(response.body)["csrf_token"]
      end
      before do
        TelegramLogin.start!(token: login_token, secret: login_secret)
        TelegramLogin.find_by(token: login_token).update!(status: "confirmed", user: create(:user))
      end

      response "200", "signed in" do
        schema "$ref" => "#/components/schemas/TelegramPoll"
        run_test! do
          body = JSON.parse(response.body)
          expect(body).to include("status" => "confirmed")
          expect(body).not_to have_key("token")
        end
      end

      response "410", "over: rejected, expired, or not this client's" do
        schema "$ref" => "#/components/schemas/TelegramPoll"
        let(:"X-Login-Secret") { "not-the-secret" }
        run_test!
      end

      response "422", "no CSRF token" do
        schema type: :object, additionalProperties: false,
               properties: { error: { type: :string }, code: { type: :string, enum: %w[invalid_csrf] } },
               required: %w[error code]
        let(:"X-CSRF-Token") { "forged" }
        run_test!
      end
    end
  end

  path "/auth/csrf" do
    get "The web session's CSRF token" do
      tags "Auth"
      operationId "getCsrf"
      description "Starts a session cookie if there is none. Send it as X-CSRF-Token with every change " \
                  "made with the cookie."
      produces "application/json"
      security []

      response "200", "the token" do
        schema type: :object, additionalProperties: false,
               properties: { csrf_token: { type: :string } }, required: %w[csrf_token]
        run_test!
      end
    end
  end

  path "/auth/sign_out" do
    delete "Sign out" do
      tags "Auth"
      operationId "signOut"
      description "Revokes the JWT, or ends the cookie session (with X-CSRF-Token)."
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      let(:Authorization) { auth_headers(create(:user))["Authorization"] }

      response "200", "signed out" do
        schema type: :object, additionalProperties: false,
               properties: { message: { type: :string } }, required: %w[message]
        run_test!
      end
    end
  end
end
