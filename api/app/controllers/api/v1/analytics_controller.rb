# frozen_string_literal: true

module Api
  module V1
    class AnalyticsController < BaseController
      def dashboard
        render json: {
          balance: calculate_balance,
          this_month: this_month_stats,
          recent_transactions: recent_transactions
        }
      end

      def by_category
        start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
        end_date = parse_date(params[:end_date]) || Date.current.end_of_month
        transaction_type = params[:type] || 'expense'

        transactions = current_user.transactions
                                   .where(transaction_type: transaction_type)
                                   .by_date_range(start_date, end_date)
        transactions = transactions.where(account_id: params[:account_id]) if params[:account_id].present?

        by_category = transactions.group(:category_id).sum(:converted_amount)

        # Preload all categories in one query to avoid N+1
        category_ids = by_category.keys
        categories = Category.where(id: category_ids).index_by(&:id)

        # Also fetch parent categories for subcategories
        parent_ids = categories.values.map(&:parent_id).compact.uniq
        parent_categories = Category.where(id: parent_ids).index_by(&:id)

        result = by_category.map do |category_id, amount|
          category = categories[category_id]
          next unless category

          parent = category.parent_id ? parent_categories[category.parent_id] : nil

          {
            category_id: category_id,
            category_name: category.name,
            category_color: category.color,
            category_icon: category.icon,
            parent_id: category.parent_id,
            parent_name: parent&.name,
            parent_color: parent&.color,
            parent_icon: parent&.icon,
            amount: amount.to_f,
            percentage: 0
          }
        end.compact

        total = result.sum { |r| r[:amount] }
        result.each { |r| r[:percentage] = total.positive? ? (r[:amount] / total * 100).round(1) : 0 }

        render json: {
          data: result.sort_by { |r| -r[:amount] },
          total: total,
          period: { start_date: start_date, end_date: end_date }
        }
      end

      def by_period
        period = params[:period] || 'monthly'
        months_count = (params[:months] || 6).to_i
        transaction_type = params[:type]
        account_id = params[:account_id]

        result = case period
                 when 'daily'
                   daily_stats(30, transaction_type, account_id)
                 when 'weekly'
                   weekly_stats(12, transaction_type, account_id)
                 when 'monthly'
                   monthly_stats(months_count, transaction_type, account_id)
                 when 'yearly'
                   yearly_stats(3, transaction_type, account_id)
                 end

        render json: result
      end

      def trends
        months = (params[:months] || 6).to_i

        income_data = monthly_totals(:income, months)
        expense_data = monthly_totals(:expense, months)

        render json: {
          income: income_data,
          expense: expense_data,
          balance: income_data.zip(expense_data).map { |i, e| { month: i[:month], amount: i[:amount] - e[:amount] } }
        }
      end

      def summary
        start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
        end_date = parse_date(params[:end_date]) || Date.current.end_of_month

        transactions = current_user.transactions.by_date_range(start_date, end_date)

        income = transactions.incomes.sum(:converted_amount)
        expense = transactions.expenses.sum(:converted_amount)
        cashback = transactions.expenses.sum(:cashback_amount)

        render json: {
          income: income.to_f,
          expense: expense.to_f,
          cashback: cashback.to_f,
          net_expense: (expense - cashback).to_f,
          balance: (income - expense + cashback).to_f,
          transaction_count: transactions.count,
          period: { start_date: start_date, end_date: end_date }
        }
      end

      private

      def calculate_balance
        income = current_user.transactions.incomes.sum(:converted_amount)
        expense = current_user.transactions.expenses.sum(:converted_amount)
        accounts_balance = current_user.accounts.sum(:balance)

        {
          total_income: income.to_f,
          total_expense: expense.to_f,
          balance: accounts_balance.to_f,
          currency: current_user.default_currency
        }
      end

      def this_month_stats
        transactions = current_user.transactions.this_month

        {
          income: transactions.incomes.sum(:converted_amount).to_f,
          expense: transactions.expenses.sum(:converted_amount).to_f,
          transaction_count: transactions.count
        }
      end

      def recent_transactions
        current_user.transactions
                    .includes(:category)
                    .recent
                    .limit(5)
                    .map do |t|
          TransactionSerializer.new(t).serializable_hash[:data][:attributes]
        end
      end

      def monthly_stats(months_count, transaction_type, account_id = nil)
        result = []

        months_count.times do |i|
          date = i.months.ago
          start_date = date.beginning_of_month
          end_date = date.end_of_month

          transactions = current_user.transactions.by_date_range(start_date, end_date)
          transactions = transactions.where(transaction_type: transaction_type) if transaction_type
          transactions = transactions.where(account_id: account_id) if account_id.present?

          result << {
            period: date.strftime('%Y-%m'),
            label: date.strftime('%B %Y'),
            income: transactions.incomes.sum(:converted_amount).to_f,
            expense: transactions.expenses.sum(:converted_amount).to_f
          }
        end

        result.reverse
      end

      def weekly_stats(weeks_count, transaction_type, account_id = nil)
        result = []

        weeks_count.times do |i|
          start_date = i.weeks.ago.beginning_of_week
          end_date = i.weeks.ago.end_of_week

          transactions = current_user.transactions.by_date_range(start_date, end_date)
          transactions = transactions.where(transaction_type: transaction_type) if transaction_type
          transactions = transactions.where(account_id: account_id) if account_id.present?

          result << {
            period: start_date.strftime('%Y-W%V'),
            label: "#{start_date.strftime('%d %b')} - #{end_date.strftime('%d %b')}",
            income: transactions.incomes.sum(:converted_amount).to_f,
            expense: transactions.expenses.sum(:converted_amount).to_f
          }
        end

        result.reverse
      end

      def daily_stats(days_count, transaction_type, account_id = nil)
        result = []

        days_count.times do |i|
          date = i.days.ago.to_date

          transactions = current_user.transactions.where(transaction_date: date)
          transactions = transactions.where(transaction_type: transaction_type) if transaction_type
          transactions = transactions.where(account_id: account_id) if account_id.present?

          result << {
            period: date.strftime('%Y-%m-%d'),
            label: date.strftime('%d %b'),
            income: transactions.incomes.sum(:converted_amount).to_f,
            expense: transactions.expenses.sum(:converted_amount).to_f
          }
        end

        result.reverse
      end

      def yearly_stats(years_count, transaction_type, account_id = nil)
        result = []

        years_count.times do |i|
          date = i.years.ago
          start_date = date.beginning_of_year
          end_date = date.end_of_year

          transactions = current_user.transactions.by_date_range(start_date, end_date)
          transactions = transactions.where(transaction_type: transaction_type) if transaction_type
          transactions = transactions.where(account_id: account_id) if account_id.present?

          result << {
            period: date.strftime('%Y'),
            label: date.strftime('%Y'),
            income: transactions.incomes.sum(:converted_amount).to_f,
            expense: transactions.expenses.sum(:converted_amount).to_f
          }
        end

        result.reverse
      end

      def monthly_totals(type, months)
        result = []

        months.times do |i|
          date = i.months.ago
          amount = current_user.transactions
                               .where(transaction_type: type)
                               .by_date_range(date.beginning_of_month, date.end_of_month)
                               .sum(:converted_amount)

          result << { month: date.strftime('%Y-%m'), amount: amount.to_f }
        end

        result.reverse
      end

      def parse_date(date_string)
        return nil unless date_string

        Date.parse(date_string)
      rescue Date::Error
        nil
      end
    end
  end
end

