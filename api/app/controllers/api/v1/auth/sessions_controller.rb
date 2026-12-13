# frozen_string_literal: true

module Api
  module V1
    module Auth
      # Sign out only: signing in happens through Telegram (Auth::TelegramController).
      class SessionsController < Devise::SessionsController
        respond_to :json
        skip_before_action :verify_signed_out_user, only: :destroy

        def destroy
          # Revoke token by adding to denylist
          token = request.headers['Authorization']&.split(' ')&.last
          if token
            begin
              decoded = JWT.decode(token, nil, false)
              jti = decoded[0]['jti']
              exp = Time.at(decoded[0]['exp'])
              JwtDenylist.find_or_create_by!(jti: jti, exp: exp)
            rescue JWT::DecodeError
              # Token invalid, ignore
            end
          end
          
          render json: { message: 'Logged out successfully' }, status: :ok
        end
      end
    end
  end
end

