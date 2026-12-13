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
          render json: { errors: current_user.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # Deletes the account and all its data for good. The JWT dies with the user.
      def destroy
        current_user.erase!
        head :no_content
      end

      private

      def user_params
        params.require(:user).permit(:name, :default_currency)
      end
    end
  end
end

