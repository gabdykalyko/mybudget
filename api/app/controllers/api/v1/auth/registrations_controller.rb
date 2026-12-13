# frozen_string_literal: true

module Api
  module V1
    module Auth
      class RegistrationsController < Devise::RegistrationsController
        respond_to :json
        rate_limit to: 10, within: 3.minutes, only: :create,
                   with: -> { render json: { errors: ['Слишком много попыток. Попробуйте через пару минут.'] }, status: :too_many_requests }
        before_action :ensure_signup_open, only: :create

        private

        # A personal instance on the open internet: set ALLOW_SIGNUP=false once the family has accounts.
        def ensure_signup_open
          return unless ENV['ALLOW_SIGNUP'] == 'false'

          render json: { errors: ['Регистрация закрыта'] }, status: :forbidden
        end

        def respond_with(resource, _opts = {})
          if resource.persisted?
            # Create default categories and accounts for new user
            Category.create_defaults_for_user(resource)
            Account.create_defaults_for_user(resource)
            
            # Generate JWT token so user is logged in immediately
            token = Warden::JWTAuth::UserEncoder.new.call(resource, :api_v1_user, nil).first

            render json: {
              message: 'Signed up successfully',
              user: UserSerializer.new(resource).serializable_hash[:data][:attributes],
              token: token
            }, status: :created
          else
            render json: {
              errors: resource.errors.full_messages
            }, status: :unprocessable_entity
          end
        end

        def sign_up_params
          params.require(:user).permit(:email, :password, :password_confirmation, :name, :default_currency)
        end
      end
    end
  end
end

