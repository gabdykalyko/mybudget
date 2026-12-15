# frozen_string_literal: true

# What the analytics count, the same for the site's /analytics and the API's
# /analytics/summary, /by_category and /by_period (which the app reads): one
# place, so the two never count differently (STANDARDS §8). A period is a
# range of dates, or nil for all time; an account narrows it.
class Report
  Group = Struct.new(:id, :name, :color, :icon, :amount, :percentage, :subcategories, keyword_init: true)

  def initialize(user, today: Date.current)
    @user = user
    @today = today
  end

  # Income, expense, cashback and what was saved (income − expense + cashback).
  def summary(range, account_id: nil)
    scope = operations(range, account_id)
    income = scope.incomes.sum(:converted_amount)
    expense = scope.expenses.sum(:converted_amount)
    cashback = scope.expenses.sum(:cashback_amount)
    {
      income: income.to_f,
      expense: expense.to_f,
      cashback: cashback.to_f,
      net_expense: (expense - cashback).to_f,
      balance: (income - expense + cashback).to_f,
      transaction_count: scope.count
    }
  end

  # Each category's amount of one type, with its parent's name and colours,
  # biggest first, and each one's share of the total.
  def by_category(type, range, account_id: nil)
    sums = operations(range, account_id).where(transaction_type: type).group(:category_id).sum(:converted_amount)
    categories = Category.where(id: sums.keys).index_by(&:id)
    parents = Category.where(id: categories.values.filter_map(&:parent_id).uniq).index_by(&:id)

    rows = sums.filter_map do |category_id, amount|
      category = categories[category_id] or next
      parent = parents[category.parent_id]
      {
        category_id: category_id, category_name: category.name, category_color: category.color, category_icon: category.icon,
        parent_id: category.parent_id, parent_name: parent&.name, parent_color: parent&.color, parent_icon: parent&.icon,
        amount: amount.to_f, percentage: 0
      }
    end
    total = rows.sum { |row| row[:amount] }
    rows.each { |row| row[:percentage] = total.positive? ? (row[:amount] / total * 100).round(1) : 0 }
    { data: rows.sort_by { |row| -row[:amount] }, total: total }
  end

  # The last `count` months, oldest first: income and expense in each.
  def monthly(count, type: nil, account_id: nil)
    (0...count).map do |back|
      month = @today << back
      scope = operations(month.all_month, account_id)
      scope = scope.where(transaction_type: type) if type
      {
        period: month.strftime("%Y-%m"),
        label: month.strftime("%B %Y"),
        income: scope.incomes.sum(:converted_amount).to_f,
        expense: scope.expenses.sum(:converted_amount).to_f
      }
    end.reverse
  end

  # The app's "category breakdown" (mobile/lib/analytics.ts groupCategories):
  # a subcategory's amount counts towards its parent, which lists it.
  def self.groups(by_category)
    groups = {}
    by_category[:data].each do |row|
      key = row[:parent_id] || row[:category_id]
      group = groups[key] ||= Group.new(id: key, name: row[:parent_name] || row[:category_name], color: row[:parent_color] || row[:category_color],
                                        icon: row[:parent_icon] || row[:category_icon], amount: 0.0, percentage: 0, subcategories: [])
      group.amount += row[:amount]
      if row[:parent_id]
        group.subcategories << row
      else
        group.name, group.color, group.icon = row.values_at(:category_name, :category_color, :category_icon)
      end
    end
    total = by_category[:total]
    groups.values.each do |group|
      group.percentage = total.positive? ? (group.amount / total * 100).round(1) : 0
      group.subcategories.sort_by! { |row| -row[:amount] }
    end.sort_by { |group| -group.amount }
  end

  # Savings as a share of income, one decimal; 0 without income.
  def self.savings_rate(summary)
    summary[:income].positive? ? (summary[:balance] / summary[:income] * 100).round(1) : 0
  end

  def self.monthly_averages(months)
    count = [ months.size, 1 ].max
    income = months.sum { |m| m[:income] } / count
    expense = months.sum { |m| m[:expense] } / count
    { income: income, expense: expense, savings: income - expense }
  end

  private

  def operations(range, account_id)
    scope = @user.transactions
    scope = scope.where(transaction_date: range) if range
    scope = scope.where(account_id: account_id) if account_id.present?
    scope
  end
end
