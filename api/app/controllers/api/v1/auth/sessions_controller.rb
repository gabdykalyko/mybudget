# frozen_string_literal: true

module Api
  module V1
    module Auth
      class SessionsController < Devise::SessionsController
        respond_to :json
        rate_limit to: 10, within: 3.minutes, only: :create,
                   with: -> { render json: { errors: ['Слишком много попыток. Попробуйте через пару минут.'] }, status: :too_many_requests }
        skip_before_action :verify_signed_out_user, only: :destroy

        def create
          user = User.find_by(email: sign_in_params[:email])
          
          if user&.valid_password?(sign_in_params[:password])
            token = Warden::JWTAuth::UserEncoder.new.call(user, :api_v1_user, nil).first
            
            render json: {
              message: 'Logged in successfully',
              user: UserSerializer.new(user).serializable_hash[:data][:attributes],
              token: token
            }, status: :ok
          else
            render json: { error: 'Invalid email or password' }, status: :unauthorized
          end
        end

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

        private

        def sign_in_params
          params.require(:user).permit(:email, :password)
        end
      end
    end
  end
end

