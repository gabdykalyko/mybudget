# frozen_string_literal: true

module Api
  module V1
    class CategoriesController < BaseController
      before_action :set_category, only: [ :show, :update, :destroy ]

      def index
        categories = current_user.categories.top_level.includes(:subcategories).order(:category_type, :name)

        if params[:type].present?
          categories = categories.where(category_type: params[:type])
        end

        render json: CategorySerializer.new(categories).serializable_hash[:data].map { |c| c[:attributes] }
      end

      def show
        render json: CategorySerializer.new(@category).serializable_hash[:data][:attributes]
      end

      def create
        category = current_user.categories.build(category_params)

        if category.save
          render json: CategorySerializer.new(category).serializable_hash[:data][:attributes], status: :created
        else
          render json: { errors: category.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @category.update(category_params)
          render json: CategorySerializer.new(@category).serializable_hash[:data][:attributes]
        else
          render json: { errors: @category.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        if @category.transactions.exists?
          render json: { error: "Cannot delete category with existing transactions" }, status: :unprocessable_content
        else
          @category.destroy
          head :no_content
        end
      end

      private

      def set_category
        @category = current_user.categories.find(params[:id])
      end

      def category_params
        params.require(:category).permit(:name, :category_type, :color, :icon, :parent_id)
      end
    end
  end
end
