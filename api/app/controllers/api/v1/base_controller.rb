# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      # Every API call of one address together (scope "api"), before
      # anything else: the app makes a handful a screen, so this only stops a
      # flood or a script.
      rate_limit to: 300, within: 1.minute, scope: "api",
                 with: -> { render json: { error: "Too many requests" }, status: :too_many_requests }
      before_action :authenticate_api_v1_user!

      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_content

      private

      # ?page= and ?per_page= of a list: a page from 1, at most MAX_PER_PAGE
      # rows (the app asks for 100). Unbounded, one request could load every
      # row; a page below 1 made a negative OFFSET, which Postgres refuses.
      MAX_PER_PAGE = 100

      def pagination
        page = [ params[:page].to_i, 1 ].max
        per_page = params[:per_page].to_i
        per_page = per_page.positive? ? [ per_page, MAX_PER_PAGE ].min : 20
        [ page, per_page ]
      end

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
