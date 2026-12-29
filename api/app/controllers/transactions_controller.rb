# frozen_string_literal: true

# Operations on the site: the list with the app's filters (type, period,
# account), its totals and pages; adding, changing and deleting one. Only the
# person's own: every lookup goes through current_user, and the model refuses
# an account or a category that is not theirs (OwnedReferences).
class TransactionsController < SiteController
  PER_PAGE = 30

  before_action :set_transaction, only: %i[edit update destroy]
  before_action :set_choices, only: %i[new create edit update]

  # GET /transactions
  def index
    @filter = TransactionFilter.new(params)
    scope = @filter.apply(current_user.transactions)
    @totals = scope.group(:transaction_type).sum(:amount)
    @page = [ params[:page].to_i, 1 ].max
    rows = scope.includes(:category, :account).recent.offset((@page - 1) * PER_PAGE).limit(PER_PAGE + 1).to_a
    @next_page = rows.size > PER_PAGE
    @transactions = rows.first(PER_PAGE)
    @accounts = current_user.accounts.order(:name)
  end

  # GET /transactions/new?type=income
  def new
    @transaction = current_user.transactions.build(
      transaction_type: enum_param(params[:type], TransactionFilter::TYPES, "expense"),
      transaction_date: Date.current, currency: "KZT", account_id: default_account&.id
    )
  end

  # POST /transactions
  def create
    @transaction = current_user.transactions.build(transaction_params.merge(currency: "KZT"))
    @transaction.transaction_type = enum_param(params.dig(:transaction, :transaction_type), TransactionFilter::TYPES, "expense")
    drop_cashback_unless_expense

    if @transaction.save
      redirect_to return_to(transactions_path), notice: t("app.transactions.saved"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /transactions/:id/edit
  def edit; end

  # PATCH /transactions/:id
  def update
    @transaction.assign_attributes(transaction_params)
    drop_cashback_unless_expense

    if @transaction.save
      redirect_to return_to(transactions_path), notice: t("app.transactions.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /transactions/:id
  def destroy
    @transaction.destroy!
    redirect_to return_to(transactions_path), notice: t("app.transactions.deleted"), status: :see_other
  end

  private

  def set_transaction
    @transaction = current_user.transactions.find(params[:id])
  end

  # Cashback belongs to an expense, and only a positive one (as the app sends).
  def drop_cashback_unless_expense
    @transaction.cashback_amount = nil unless @transaction.expense? && @transaction.cashback_amount.to_d.positive?
  end

  def set_choices
    @categories = current_user.categories.top_level.includes(:subcategories).order(:name).group_by(&:category_type)
    @accounts = current_user.accounts.order(:name)
  end

  # What a new operation starts on, so that it moves a balance unless the
  # person says otherwise: the account of their latest operation that had one,
  # else their only account, else cash (someone new has three). Only the
  # form's choice: what is sent decides, "no account" included, and the API
  # and the recurring ones take exactly what they are given.
  def default_account
    last = current_user.transactions.where.not(account_id: nil).order(created_at: :desc, id: :desc).first
    return last.account if last

    accounts = current_user.accounts.order(:id).to_a
    accounts.one? ? accounts.first : accounts.find(&:cash?)
  end

  # The type is set apart (create only: an operation keeps its type, as in
  # the app). Amounts come as people type them.
  def transaction_params
    permitted = params.expect(transaction: %i[amount category_id account_id transaction_date description cashback_amount])
    permitted[:amount] = amount_param(permitted[:amount]) if permitted.key?(:amount)
    permitted[:cashback_amount] = amount_param(permitted[:cashback_amount]) if permitted.key?(:cashback_amount)
    permitted[:description] = permitted[:description].to_s.strip.presence if permitted.key?(:description)
    permitted
  end
end
