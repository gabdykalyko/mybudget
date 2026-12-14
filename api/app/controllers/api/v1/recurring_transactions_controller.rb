# frozen_string_literal: true

module Api
  module V1
    class RecurringTransactionsController < BaseController
      before_action :set_recurring_transaction, only: [ :show, :update, :destroy, :toggle ]

      def index
        recurring = current_user.recurring_transactions.includes(:category, :account).order(:next_date)
        render json: RecurringTransactionSerializer.new(recurring).serializable_hash[:data].map { |r| r[:attributes] }
      end

      def show
        render json: RecurringTransactionSerializer.new(@recurring_transaction).serializable_hash[:data][:attributes]
      end

      def create
        recurring = current_user.recurring_transactions.build(recurring_transaction_params)

        if recurring.save
          render json: RecurringTransactionSerializer.new(recurring).serializable_hash[:data][:attributes], status: :created
        else
          render json: { errors: recurring.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @recurring_transaction.update(recurring_transaction_params)
          render json: RecurringTransactionSerializer.new(@recurring_transaction).serializable_hash[:data][:attributes]
        else
          render json: { errors: @recurring_transaction.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @recurring_transaction.destroy
        head :no_content
      end

      def toggle
        @recurring_transaction.update!(is_active: !@recurring_transaction.is_active)
        render json: RecurringTransactionSerializer.new(@recurring_transaction).serializable_hash[:data][:attributes]
      end

      private

      def set_recurring_transaction
        @recurring_transaction = current_user.recurring_transactions.find(params[:id])
      end

      def recurring_transaction_params
        params.require(:recurring_transaction).permit(
          :account_id, :category_id, :transaction_type, :amount,
          :currency, :description, :frequency, :next_date, :is_active
        )
      end
    end
  end
end
