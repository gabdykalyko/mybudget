# frozen_string_literal: true

# Recurring operations on the site (/recurring): an expense or income that
# records itself on its day (ProcessRecurringTransactionsJob, daily at
# 01:00 UTC), paused and resumed by hand. Only the person's own, with their
# own accounts and categories (OwnedReferences).
class RecurringTransactionsController < SiteController
  FREQUENCIES = RecurringTransaction.frequencies.keys.freeze

  before_action :set_recurring, only: %i[edit update destroy toggle]
  before_action :set_choices, only: %i[new create edit update]

  # GET /recurring: active ones first, by the next day.
  def index
    @recurring = current_user.recurring_transactions.includes(:category, :account).order(is_active: :desc, next_date: :asc)
  end

  # GET /recurring/new
  def new
    @recurring = current_user.recurring_transactions.build(
      transaction_type: enum_param(params[:type], TransactionFilter::TYPES, "expense"),
      frequency: "monthly", next_date: Date.current, amount: nil
    )
  end

  # POST /recurring
  def create
    @recurring = current_user.recurring_transactions.build(recurring_params.merge(currency: "KZT", is_active: true))
    @recurring.transaction_type = enum_param(params.dig(:recurring_transaction, :transaction_type), TransactionFilter::TYPES, "expense")

    if @recurring.save
      redirect_to recurring_transactions_path, notice: t("app.recurring.created"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /recurring/:id/edit
  def edit; end

  # PATCH /recurring/:id
  def update
    if @recurring.update(recurring_params)
      redirect_to recurring_transactions_path, notice: t("app.recurring.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /recurring/:id: the operations it already recorded stay.
  def destroy
    @recurring.destroy!
    redirect_to recurring_transactions_path, notice: t("app.recurring.deleted"), status: :see_other
  end

  # PATCH /recurring/:id/toggle: pause or resume (the API's toggle).
  def toggle
    @recurring.update!(is_active: !@recurring.is_active)
    redirect_to recurring_transactions_path, status: :see_other,
                                            notice: t(@recurring.is_active ? "app.recurring.resumedNotice" : "app.recurring.pausedNotice")
  end

  private

  def set_recurring
    @recurring = current_user.recurring_transactions.find(params[:id])
  end

  def set_choices
    @categories = current_user.categories.top_level.includes(:subcategories).order(:name).group_by(&:category_type)
    @accounts = current_user.accounts.order(:name)
  end

  # The type is set apart (create only, as for an operation).
  def recurring_params
    permitted = params.expect(recurring_transaction: %i[amount category_id account_id frequency next_date description])
    permitted[:amount] = amount_param(permitted[:amount]) if permitted.key?(:amount)
    permitted[:frequency] = enum_param(permitted[:frequency], FREQUENCIES, "monthly") if permitted.key?(:frequency)
    permitted[:description] = permitted[:description].to_s.strip.presence if permitted.key?(:description)
    permitted
  end
end
