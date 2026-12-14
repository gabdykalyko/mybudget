# frozen_string_literal: true

module Api
  module V1
    class BudgetsController < BaseController
      before_action :set_budget, only: [ :show, :update, :destroy ]

      def index
        budgets = current_user.budgets.includes(:category)
        render json: budgets.map { |b| budget_with_progress(b) }
      end

      def show
        render json: budget_with_progress(@budget)
      end

      def create
        budget = current_user.budgets.build(budget_params)

        if budget.save
          render json: budget_with_progress(budget), status: :created
        else
          render json: { errors: budget.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @budget.update(budget_params)
          render json: budget_with_progress(@budget)
        else
          render json: { errors: @budget.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @budget.destroy
        head :no_content
      end

      private

      def set_budget
        @budget = current_user.budgets.find(params[:id])
      end

      def budget_params
        params.require(:budget).permit(:category_id, :amount, :currency, :period, :start_date)
      end

      def budget_with_progress(budget)
        BudgetSerializer.new(budget).serializable_hash[:data][:attributes].merge(
          spent_amount: budget.spent_amount.to_f,
          remaining_amount: budget.remaining_amount.to_f,
          progress_percentage: budget.progress_percentage.to_f,
          exceeded: budget.exceeded?
        )
      end
    end
  end
end
