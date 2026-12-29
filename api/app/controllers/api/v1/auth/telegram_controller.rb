# frozen_string_literal: true

module Api
  module V1
    module Auth
      # "Войти через Telegram": the client starts a login, shows its two-digit
      # code, opens the bot, then polls here until the person presses that code
      # in Telegram (number matching, TelegramLogin#code).
      #
      # Two polls, one per kind of client (docs/decisions.md, "The web signs in
      # with a cookie, the phone with a token"): the phone app polls
      # GET /auth/telegram/:token and gets a JWT, which it keeps in
      # expo-secure-store; the web polls POST /auth/telegram/:token/session and
      # gets the httpOnly session cookie instead, so no token is ever handed to
      # a script on the page.
      class TelegramController < ApplicationController
        # Each limit counts on its own (name:): without one they shared a
        # counter, so a client's own polls used up its sign-in starts.
        rate_limit to: 10, within: 3.minutes, only: :create, name: "start",
                   with: -> { render json: { errors: [ "Слишком много попыток. Попробуйте через пару минут." ] }, status: :too_many_requests }
        rate_limit to: 120, within: 1.minute, only: %i[show session_poll], name: "poll",
                   with: -> { render json: { status: "pending" }, status: :too_many_requests }
        rate_limit to: 60, within: 1.minute, only: %i[status_info csrf], name: "info",
                   with: -> { render json: { error: "Too many requests" }, status: :too_many_requests }

        # Starting a sign-in changes nothing anyone is signed in as, and the
        # token poll answers only the client that holds the secret: the phone,
        # which has no cookie and no CSRF token. The cookie poll creates a
        # session, so it always checks, signed in or not: a page elsewhere
        # must not be able to sign a visitor in as somebody else (login CSRF).
        skip_forgery_protection only: %i[status_info create show csrf]
        before_action :verify_authenticity_token, only: :session_poll

        # Whether the button should be shown at all.
        def status_info
          bot = Telegram::Client.configured? ? Telegram::Client.bot_username : nil
          render json: { enabled: bot.present?, bot: bot }
        end

        def create
          start_telegram_login
        end

        # GET /auth/telegram/:token with X-Login-Secret — the phone app.
        #
        # pending → 200; confirmed → 200 with the JWT and the user, once;
        # rejected, expired, unknown or a wrong secret → 410 (a wrong secret
        # looks exactly like an unknown token).
        def show
          answer_poll(cookie: false)
        end

        # POST /auth/telegram/:token/session with X-Login-Secret and
        # X-CSRF-Token — the web. The same answers, but "confirmed" signs this
        # browser in with the session cookie and hands back the new session's
        # CSRF token instead of a JWT.
        def session_poll
          answer_poll(cookie: true)
        end

        # GET /auth/csrf — the web's CSRF token for this session. Starts a
        # session cookie if there was none; it holds nobody until a sign-in.
        def csrf
          render json: { csrf_token: form_authenticity_token }
        end

        private

        def answer_poll(cookie:)
          login = TelegramLogin.find_by(token: params[:token])
          unless login&.secret_matches?(request.headers["X-Login-Secret"])
            return render(json: { status: "expired" }, status: :gone)
          end

          if login.collectable? && claim(login)
            signed_in(login.user, cookie: cookie)
          elsif login.status == "rejected"
            render json: { status: "rejected" }, status: :gone
          elsif login.status != "pending" || login.expired?
            render json: { status: "expired" }, status: :gone
          else
            render json: { status: "pending" }
          end
        end

        def signed_in(user, cookie:)
          body = { status: "confirmed", user: UserSerializer.new(user).serializable_hash[:data][:attributes] }
          if cookie
            # A fresh session, so nothing a visitor carried in before signing
            # in (session fixation) survives into the signed-in one.
            reset_session
            sign_in(:api_v1_user, user)
            render json: body.merge(csrf_token: form_authenticity_token)
          else
            token = Warden::JWTAuth::UserEncoder.new.call(user, :api_v1_user, nil).first
            render json: body.merge(token: token)
          end
        end

        def start_telegram_login
          return render(json: { errors: [ "Telegram не настроен" ] }, status: :service_unavailable) unless Telegram::Client.configured?

          login = TelegramLogin.start!(token: params.require(:token), secret: params.require(:secret),
                                       client_info: device_summary, locale: params[:locale])
          # `code`: the client shows it, the person presses it in the bot.
          render json: { url: "https://t.me/#{Telegram::Client.bot_username}?start=login_#{login.token}",
                         code: login.code, expires_in: TelegramLogin::TTL.to_i }, status: :created
        rescue ActiveRecord::RecordInvalid, ArgumentError
          render json: { errors: [ "Некорректный запрос" ] }, status: :unprocessable_content
        end

        def device_summary
          ua = request.user_agent.to_s
          browser = ua[/Edg|OPR|YaBrowser|Firefox|Chrome|Safari/]
          browser = { "Edg" => "Edge", "OPR" => "Opera", "YaBrowser" => "Яндекс Браузер" }.fetch(browser, browser)
          os = ua[/iPhone|iPad|Android|Windows|Mac OS X|Linux/]
          os = { "Mac OS X" => "macOS" }.fetch(os, os)
          [ browser, os ].compact.join(" на ").presence
        end

        # Atomic: a confirmed login hands out exactly one session.
        def claim(login)
          TelegramLogin.where(id: login.id, status: "confirmed").live.update_all(status: "used", updated_at: Time.current) == 1
        end
      end
    end
  end
end
