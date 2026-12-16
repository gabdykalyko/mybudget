# frozen_string_literal: true

module Api
  module V1
    class AnalyticsController < BaseController
      # How far back a monthly report may go. Each month is a few queries, so
      # an unbounded ?months= would let one request hold a Puma thread for
      # as long as it likes (the app asks for 6).
      MAX_MONTHS = 36
      def dashboard
        overview = Overview.new(current_user)
        render json: {
          balance: overview.balance,
          this_month: overview.this_month,
          recent_transactions: overview.recent_transactions.map do |t|
            TransactionSerializer.new(t).serializable_hash[:data][:attributes]
          end
        }
      end

      def by_category
        start_date = parse_date(params[:start_date]) || Date.current.beginning_of_month
        end_date = parse_date(params[:end_date]) || Date.current.end_of_month
        result = report.by_category(params[:type] || "expense", start_date..end_date, account_id: params[:account_id])

        render json: result.merge(period: { start_date: start_date, end_date: end_date })
      end

      def by_period
        period = params[:period] || "monthly"
        months_count = months_param
        transaction_type = params[:type]
        account_id = params[:account_id]

        result = case period
        when "daily"
                   daily_stats(30, transaction_type, account_id)
        when "weekly"
                   weekly_stats(12, transaction_type, account_id)
        when "monthly"
                   monthly_stats(months_count, transaction_type, account_id)
        when "yearly"
                   yearly_stats(3, transaction_type, account_id)
        end

        render json: result
      end

      def trends
        months = months_param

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

        render json: report.summary(start_date..end_date).merge(period: { start_date: start_date, end_date: end_date })
      end

      private

      # 1..MAX_MONTHS; missing or not a number is the default 6.
      def months_param
        months = params[:months].to_i
        months.positive? ? [ months, MAX_MONTHS ].min : 6
      end

      def report
        @report ||= Report.new(current_user)
      end

      def monthly_stats(months_count, transaction_type, account_id = nil)
        report.monthly(months_count, type: transaction_type, account_id: account_id)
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
            period: start_date.strftime("%Y-W%V"),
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
            period: date.strftime("%Y-%m-%d"),
            label: date.strftime("%d %b"),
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
            period: date.strftime("%Y"),
            label: date.strftime("%Y"),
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

          result << { month: date.strftime("%Y-%m"), amount: amount.to_f }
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
