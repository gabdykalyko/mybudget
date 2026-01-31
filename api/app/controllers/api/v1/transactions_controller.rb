# frozen_string_literal: true

module Api
  module V1
    class TransactionsController < BaseController
      before_action :set_transaction, only: [:show, :update, :destroy]

      def index
        transactions = current_user.transactions.includes(:category, :account).recent

        # Filters
        transactions = transactions.by_date_range(params[:start_date], params[:end_date]) if params[:start_date] && params[:end_date]
        transactions = transactions.by_category(params[:category_id]) if params[:category_id]
        transactions = transactions.where(transaction_type: params[:type]) if params[:type]
        transactions = transactions.by_currency(params[:currency]) if params[:currency]
        transactions = transactions.where(account_id: params[:account_id]) if params[:account_id]

        # Pagination
        page = (params[:page] || 1).to_i
        per_page = (params[:per_page] || 20).to_i
        transactions = transactions.offset((page - 1) * per_page).limit(per_page)

        serialized = TransactionSerializer.new(transactions).serializable_hash
        data = serialized[:data] || []
        render json: data.map { |t| t[:attributes] }
      end

      def show
        render json: TransactionSerializer.new(@transaction, include: [:category, :account]).serializable_hash[:data][:attributes]
      end

      def create
        transaction = current_user.transactions.build(transaction_params)

        if transaction.save
          render json: TransactionSerializer.new(transaction).serializable_hash[:data][:attributes], status: :created
        else
          render json: { errors: transaction.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def update
        if @transaction.update(transaction_params)
          render json: TransactionSerializer.new(@transaction).serializable_hash[:data][:attributes]
        else
          render json: { errors: @transaction.errors.full_messages }, status: :unprocessable_entity
        end
      end

      def destroy
        @transaction.destroy
        head :no_content
      end

      private

      def set_transaction
        @transaction = current_user.transactions.find(params[:id])
      end

      def transaction_params
        params.require(:transaction).permit(:account_id, :category_id, :transaction_type, :amount, :currency, :description, :transaction_date)
      end
    end
  end
end

