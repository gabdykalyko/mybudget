# frozen_string_literal: true

module Api
  module V1
    class UsersController < BaseController
      def show
        render json: UserSerializer.new(current_user).serializable_hash[:data][:attributes]
      end

      def update
        if current_user.update(user_params)
          render json: UserSerializer.new(current_user).serializable_hash[:data][:attributes]
        else
          render json: { errors: current_user.errors.full_messages }, status: :unprocessable_content
        end
      end

      # Deletes the account and all its data for good. The JWT dies with the user,
      # and a web session is ended with it.
      def destroy
        current_user.erase!
        reset_session unless bearer_request?
        head :no_content
      end

      # DELETE /user/sessions: "Выйти на всех устройствах". Every cookie
      # session and every token of this person stops working, the one this
      # request came with included (User#revoke_sessions!).
      def revoke_sessions
        current_user.revoke_sessions!
        reset_session unless bearer_request?
        head :no_content
      end

      private

      def user_params
        params.require(:user).permit(:name, :default_currency)
      end
    end
  end
end
