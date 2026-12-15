# frozen_string_literal: true

# Analytics on the site (the app's «Аналитика»): the period's income,
# expense, savings and savings rate; monthly budgets against what was spent;
# where the money went by category; six months of income and expense and
# their averages. The numbers are Report's, the same the API gives the app.
class AnalyticsController < SiteController
  MONTHS = 6

  # GET /analytics?type=income&period=lastMonth&account_id=1
  def show
    @filter = TransactionFilter.new(params, default_period: "thisMonth", default_type: "expense")
    report = Report.new(current_user)
    account_id = @filter.account_id

    @summary = report.summary(@filter.range, account_id: account_id)
    @rate = Report.savings_rate(@summary)
    by_category = report.by_category(@filter.type, @filter.range, account_id: account_id)
    @total = by_category[:total]
    @groups = Report.groups(by_category)
    @months = report.monthly(MONTHS, account_id: account_id)
    @averages = Report.monthly_averages(@months)
    @budgets = current_user.budgets.monthly.includes(:category).order(:created_at)
    @accounts = current_user.accounts.order(:name)
  end
end
