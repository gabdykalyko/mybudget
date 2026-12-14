# frozen_string_literal: true

module Api
  module V1
    class TransfersController < BaseController
      before_action :set_transfer, only: [ :show, :update, :destroy ]

      def index
        transfers = current_user.transfers.includes(:from_account, :to_account).recent

        # Filters
        if params[:start_date] && params[:end_date]
          transfers = transfers.by_date_range(params[:start_date], params[:end_date])
        end

        # Pagination
        page = (params[:page] || 1).to_i
        per_page = (params[:per_page] || 20).to_i
        transfers = transfers.offset((page - 1) * per_page).limit(per_page)

        serialized = TransferSerializer.new(transfers).serializable_hash
        data = serialized[:data] || []
        render json: data.map { |t| t[:attributes] }
      end

      def show
        render json: TransferSerializer.new(@transfer).serializable_hash[:data][:attributes]
      end

      def create
        transfer = current_user.transfers.build(transfer_params)

        if transfer.save
          render json: TransferSerializer.new(transfer).serializable_hash[:data][:attributes], status: :created
        else
          render json: { errors: transfer.errors.full_messages }, status: :unprocessable_content
        end
      end

      def update
        if @transfer.update(transfer_params)
          render json: TransferSerializer.new(@transfer).serializable_hash[:data][:attributes]
        else
          render json: { errors: @transfer.errors.full_messages }, status: :unprocessable_content
        end
      end

      def destroy
        @transfer.destroy
        head :no_content
      end

      private

      def set_transfer
        @transfer = current_user.transfers.find(params[:id])
      end

      def transfer_params
        params.require(:transfer).permit(:from_account_id, :to_account_id, :amount, :currency, :description, :transfer_date)
      end
    end
  end
end
