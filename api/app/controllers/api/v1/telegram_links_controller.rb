# frozen_string_literal: true

module Api
  module V1
    # Link Telegram to an existing (email) account, or unlink it.
    # Polling the link goes through Auth::TelegramController#show like a login.
    class TelegramLinksController < BaseController
      include TelegramLoginPolling

      rate_limit to: 10, within: 3.minutes, only: :create

      def create
        start_telegram_login(purpose: 'link', user: current_user)
      end

      def destroy
        # A Telegram-only account would lock itself out.
        unless current_user.real_email?
          return render json: { errors: ['Сначала добавьте email и пароль, иначе вы не сможете войти'] },
                        status: :unprocessable_entity
        end

        current_user.update!(telegram_id: nil, telegram_username: nil)
        render json: UserSerializer.new(current_user).serializable_hash[:data][:attributes]
      end
    end
  end
end
