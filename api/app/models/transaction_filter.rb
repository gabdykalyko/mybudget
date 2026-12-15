# frozen_string_literal: true

# What the operations list is narrowed to, read from the page's query string:
# a type, a period and an account, as in the app (mobile/app/(tabs)/
# transactions.tsx, mobile/lib/dates.ts). A value it does not know counts as
# "all", so a hand-edited address shows everything instead of failing.
class TransactionFilter
  TYPES = %w[expense income].freeze
  PRESETS = %w[today thisWeek thisMonth lastMonth thisYear].freeze

  attr_reader :type, :period, :account_id, :from, :to

  # default_period: what an address without one shows ("all" for the list,
  # "thisMonth" for analytics); default_type likewise (nil is both types).
  def initialize(params, today: Date.current, default_period: "all", default_type: nil)
    @today = today
    @default_period = default_period
    @type = params[:type].to_s.presence_in(TYPES) || default_type
    @account_id = params[:account_id].to_s[/\A\d+\z/]&.to_i
    @from = parse(params[:from])
    @to = parse(params[:to])
    @period = params[:period].to_s
    @period = "custom" if @period.blank? && (@from || @to)
    @period = default_period if @period.blank?
    @period = "all" unless PRESETS.include?(@period) || (@period == "custom" && @from && @to && @from <= @to)
  end

  # The first and last day, both included; nil for all time.
  def range
    case period
    when "today" then @today..@today
    when "thisWeek" then @today.beginning_of_week(:monday)..@today.end_of_week(:monday)
    when "thisMonth" then @today.all_month
    when "lastMonth" then @today.prev_month.all_month
    when "thisYear" then @today.beginning_of_year..@today
    when "custom" then from..to
    end
  end

  def apply(scope)
    scope = scope.where(transaction_type: type) if type
    scope = scope.where(account_id: account_id) if account_id
    scope = scope.where(transaction_date: range) if range
    scope
  end

  def any?
    type || account_id || range
  end

  # The query string for this filter (and a page), without the defaults.
  def to_query(**extra)
    {
      type: type, account_id: account_id, period: (period unless period == @default_period),
      from: (from&.iso8601 if period == "custom"), to: (to&.iso8601 if period == "custom")
    }.merge(extra).compact
  end

  private

  def parse(value)
    Date.iso8601(value.to_s) if value.to_s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  rescue Date::Error
    nil
  end
end
