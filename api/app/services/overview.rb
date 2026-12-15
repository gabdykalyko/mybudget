# frozen_string_literal: true

# The money at a glance, the same for the site's home page and the API's
# /analytics/dashboard (which the app reads): the balance across the person's
# accounts, this month's income and expense, the last operations. One place,
# so the two never count differently (STANDARDS §8: rules live on the server).
class Overview
  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  def balance
    {
      total_income: @user.transactions.incomes.sum(:converted_amount).to_f,
      total_expense: @user.transactions.expenses.sum(:converted_amount).to_f,
      balance: @user.accounts.sum(:balance).to_f,
      currency: @user.default_currency
    }
  end

  def this_month
    transactions = @user.transactions.by_date_range(@today.beginning_of_month, @today.end_of_month)
    {
      income: transactions.incomes.sum(:converted_amount).to_f,
      expense: transactions.expenses.sum(:converted_amount).to_f,
      transaction_count: transactions.count
    }
  end

  def recent_transactions(limit = 5)
    @user.transactions.includes(:category, :account).recent.limit(limit)
  end
end
