# frozen_string_literal: true

module Api
  module V1
    module Auth
      # Sign out only: signing in happens through Telegram (Auth::TelegramController).
      # A Bearer token is denylisted; a cookie session is ended.
      class SessionsController < Devise::SessionsController
        respond_to :json
        skip_before_action :verify_signed_out_user, only: :destroy

        def destroy
          # Revoke token by adding to denylist
          token = request.headers["Authorization"]&.split(" ")&.last
          if token
            begin
              decoded = JWT.decode(token, nil, false)
              jti = decoded[0]["jti"]
              exp = Time.at(decoded[0]["exp"])
              JwtDenylist.find_or_create_by!(jti: jti, exp: exp)
            rescue JWT::DecodeError
              # Token invalid, ignore
            end
          end

          # The web's cookie session ends here (the request carried its CSRF
          # token: ApplicationController checks every signed-in cookie request).
          unless bearer_request?
            sign_out(:api_v1_user)
            reset_session
          end

          render json: { message: "Logged out successfully" }, status: :ok
        end
      end
    end
  end
end
