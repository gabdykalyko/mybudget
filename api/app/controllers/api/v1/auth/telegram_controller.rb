# frozen_string_literal: true

module Api
  module V1
    module Auth
      # "Войти через Telegram": the browser starts a login, opens the bot, then polls here
      # until the person confirms in Telegram.
      class TelegramController < ApplicationController
        rate_limit to: 10, within: 3.minutes, only: :create,
                   with: -> { render json: { errors: [ "Слишком много попыток. Попробуйте через пару минут." ] }, status: :too_many_requests }
        rate_limit to: 120, within: 1.minute, only: :show,
                   with: -> { render json: { status: "pending" }, status: :too_many_requests }

        # Whether the button should be shown at all.
        def status_info
          bot = Telegram::Client.configured? ? Telegram::Client.bot_username : nil
          render json: { enabled: bot.present?, bot: bot }
        end

        def create
          start_telegram_login
        end

        # pending → 200 {status: pending}; confirmed → session token (once);
        # rejected/expired/unknown → 410.
        def show
          login = TelegramLogin.find_by(token: params[:token])
          unless login&.secret_matches?(request.headers["X-Login-Secret"])
            return render(json: { status: "expired" }, status: :gone)
          end

          if login.status == "confirmed" && claim(login)
            token = Warden::JWTAuth::UserEncoder.new.call(login.user, :api_v1_user, nil).first
            render json: { status: "confirmed", token: token,
                           user: UserSerializer.new(login.user).serializable_hash[:data][:attributes] }
          elsif login.status == "rejected"
            render json: { status: "rejected" }, status: :gone
          elsif login.status != "pending" || login.expired?
            render json: { status: "expired" }, status: :gone
          else
            render json: { status: "pending" }
          end
        end

        private

        def start_telegram_login
          return render(json: { errors: [ "Telegram не настроен" ] }, status: :service_unavailable) unless Telegram::Client.configured?

          login = TelegramLogin.start!(token: params.require(:token), secret: params.require(:secret),
                                       client_info: device_summary)
          render json: { url: "https://t.me/#{Telegram::Client.bot_username}?start=login_#{login.token}",
                         expires_in: TelegramLogin::TTL.to_i }, status: :created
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
          TelegramLogin.where(id: login.id, status: "confirmed").update_all(status: "used", updated_at: Time.current) == 1
        end
      end
    end
  end
end
