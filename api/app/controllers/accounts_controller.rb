# frozen_string_literal: true

# Accounts on the site (the app's «Счета»): the total, each account with its
# balance, adding, changing and deleting one. Only the person's own.
class AccountsController < SiteController
  TYPES = Account.account_types.keys.freeze

  before_action :set_account, only: %i[edit update destroy]

  # GET /accounts
  def index
    @accounts = current_user.accounts.order(:name)
  end

  # GET /accounts/new
  def new
    @account = current_user.accounts.build(account_type: "card", color: helpers.swatches[8], balance: nil)
  end

  # POST /accounts
  def create
    @account = current_user.accounts.build(account_params.merge(currency: "KZT"))

    if @account.save
      redirect_to accounts_path, notice: t("app.accounts.created"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /accounts/:id/edit
  def edit; end

  # PATCH /accounts/:id
  def update
    if @account.update(account_params)
      redirect_to accounts_path, notice: t("app.accounts.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /accounts/:id: its operations stay, without an account; its
  # transfers go (as through the API).
  def destroy
    @account.destroy!
    redirect_to accounts_path, notice: t("app.accounts.deleted"), status: :see_other
  end

  private

  def set_account
    @account = current_user.accounts.find(params[:id])
  end

  # An empty balance is 0, as in the app.
  def account_params
    permitted = params.expect(account: %i[name account_type balance color])
    permitted[:name] = permitted[:name].to_s.strip if permitted.key?(:name)
    permitted[:account_type] = enum_param(permitted[:account_type], TYPES, "card") if permitted.key?(:account_type)
    permitted[:balance] = amount_param(permitted[:balance]) || "0" if permitted.key?(:balance)
    permitted
  end
end
