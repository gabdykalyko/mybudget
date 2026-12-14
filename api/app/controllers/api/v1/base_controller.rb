# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      before_action :authenticate_api_v1_user!

      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_content

      private

      def current_user
        current_api_v1_user
      end

      def not_found
        render json: { error: "Record not found" }, status: :not_found
      end

      def unprocessable_content(exception)
        render json: { errors: exception.record.errors.full_messages }, status: :unprocessable_content
      end
    end
  end
end
