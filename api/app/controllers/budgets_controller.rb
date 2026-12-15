# frozen_string_literal: true

# Budgets on the site: a limit on an expense category per month, week or
# year, and how much of it the current period has used. One budget per
# category (the model says so). Only the person's own budgets and categories.
class BudgetsController < SiteController
  PERIODS = Budget.periods.keys.freeze

  before_action :set_budget, only: %i[edit update destroy]
  before_action :set_categories, only: %i[new create edit update]

  # GET /budgets
  def index
    @budgets = current_user.budgets.includes(:category).order(:created_at)
  end

  # GET /budgets/new
  def new
    @budget = current_user.budgets.build(period: "monthly", start_date: Date.current.beginning_of_month, amount: nil)
  end

  # POST /budgets
  def create
    @budget = current_user.budgets.build(budget_params.merge(currency: "KZT"))

    if @budget.save
      redirect_to budgets_path, notice: t("app.budgets.created"), status: :see_other
    else
      render :new, status: :unprocessable_content
    end
  end

  # GET /budgets/:id/edit
  def edit; end

  # PATCH /budgets/:id
  def update
    if @budget.update(budget_params)
      redirect_to budgets_path, notice: t("app.budgets.saved"), status: :see_other
    else
      render :edit, status: :unprocessable_content
    end
  end

  # DELETE /budgets/:id
  def destroy
    @budget.destroy!
    redirect_to budgets_path, notice: t("app.budgets.deleted"), status: :see_other
  end

  private

  def set_budget
    @budget = current_user.budgets.find(params[:id])
  end

  # Expense categories, subcategories under their parent, without the ones
  # another budget has (one budget per category).
  def set_categories
    taken = current_user.budgets.where.not(id: @budget&.id).pluck(:category_id)
    parents = current_user.categories.expenses.top_level.includes(:subcategories).order(:name)
    @category_choices = helpers.category_choices(parents).reject { |_, id| taken.include?(id) }
  end

  def budget_params
    permitted = params.expect(budget: %i[category_id amount period start_date])
    permitted[:amount] = amount_param(permitted[:amount]) if permitted.key?(:amount)
    permitted[:period] = enum_param(permitted[:period], PERIODS, "monthly") if permitted.key?(:period)
    permitted
  end
end
