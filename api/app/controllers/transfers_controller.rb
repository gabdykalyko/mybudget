# frozen_string_literal: true

# Moving money between two of one's accounts (the app's TransferSheet). The
# model checks that both accounts are the person's, that they differ and that
# the first holds enough.
class TransfersController < SiteController
  before_action :set_accounts

  # GET /transfers/new
  def new
    @transfer = current_user.transfers.build(transfer_date: Date.current, from_account_id: params[:from].presence)
  end

  # POST /transfers
  def create
    @transfer = current_user.transfers.build(transfer_params.merge(currency: "KZT"))

    if @transfer.save
      redirect_to return_to(accounts_path), notice: t("app.transfer.success"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  private

  def set_accounts
    @accounts = current_user.accounts.order(:name)
  end

  def transfer_params
    permitted = params.expect(transfer: %i[from_account_id to_account_id amount description transfer_date])
    permitted[:amount] = amount_param(permitted[:amount]) if permitted.key?(:amount)
    permitted[:description] = permitted[:description].to_s.strip.presence if permitted.key?(:description)
    permitted
  end
end
