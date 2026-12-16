# frozen_string_literal: true

module Api
  module V1
    module Auth
      # Sign out only: signing in happens through Telegram (Auth::TelegramController).
      # A Bearer token is denylisted; a cookie session is ended.
      class SessionsController < Devise::SessionsController
        respond_to :json
        skip_before_action :verify_signed_out_user, only: :destroy
        rate_limit to: 30, within: 1.minute, only: :destroy,
                   with: -> { render json: { error: "Too many requests" }, status: :too_many_requests }

        def destroy
          # The phone's token goes on the denylist, once its signature is
          # checked: a token that is not ours (or whose person is gone) has
          # nothing to revoke, and must not add rows or fail the request.
          if bearer_request?
            begin
              Warden::JWTAuth::TokenRevoker.new.call(request.authorization.split(" ", 2).last)
            rescue JWT::DecodeError, ActiveRecord::RecordNotFound
              nil
            end
          else
            # The web's cookie session ends here (the request carried its CSRF
            # token: ApplicationController checks every signed-in cookie request).
            sign_out(:api_v1_user)
            reset_session
          end

          render json: { message: "Logged out successfully" }, status: :ok
        end
      end
    end
  end
end
