# frozen_string_literal: true

module Api
  module V1
    class GoalsController < BaseController
      before_action :set_goal, only: [ :show, :update, :destroy, :add_amount ]

      def index
        goals = current_user.goals.order(created_at: :desc)
        render json: goals.map { |g| goal_with_progress(g) }
      end

      def show
        render json: goal_with_progress(@goal)
      end

      def create
        goal = current_user.goals.build(goal_params)

        if goal.save
          render json: goal_with_progress(goal), status: :created
        else
          render json: { errors: goal.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @goal.update(goal_params)
          render json: goal_with_progress(@goal)
        else
          render json: { errors: @goal.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @goal.destroy
        head :no_content
      end

      def add_amount
        amount = params[:amount].to_d

        if amount <= 0
          render json: { error: "Amount must be positive" }, status: :unprocessable_content
          return
        end

        @goal.add_amount!(amount)
        render json: goal_with_progress(@goal)
      end

      private

      def set_goal
        @goal = current_user.goals.find(params[:id])
      end

      def goal_params
        params.require(:goal).permit(:name, :target_amount, :current_amount, :currency, :deadline, :color, :icon)
      end

      def goal_with_progress(goal)
        GoalSerializer.new(goal).serializable_hash[:data][:attributes].merge(
          progress_percentage: goal.progress_percentage.to_f,
          remaining_amount: goal.remaining_amount.to_f,
          completed: goal.completed?,
          days_remaining: goal.days_remaining
        )
      end
    end
  end
end
