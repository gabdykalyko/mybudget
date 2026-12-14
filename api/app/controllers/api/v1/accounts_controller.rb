# frozen_string_literal: true

module Api
  module V1
    class AccountsController < BaseController
      before_action :set_account, only: [ :show, :update, :destroy ]

      def index
        accounts = current_user.accounts.order(:name)
        render json: AccountSerializer.new(accounts).serializable_hash[:data].map { |a| a[:attributes] }
      end

      def show
        render json: AccountSerializer.new(@account).serializable_hash[:data][:attributes]
      end

      def create
        account = current_user.accounts.build(account_params)

        if account.save
          render json: AccountSerializer.new(account).serializable_hash[:data][:attributes], status: :created
        else
          render json: { errors: account.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @account.update(account_params)
          render json: AccountSerializer.new(@account).serializable_hash[:data][:attributes]
        else
          render json: { errors: @account.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @account.destroy
        head :no_content
      end

      private

      def set_account
        @account = current_user.accounts.find(params[:id])
      end

      def account_params
        params.require(:account).permit(:name, :account_type, :balance, :currency, :color, :icon)
      end
    end
  end
end
