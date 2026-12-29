# frozen_string_literal: true

class Budget < ApplicationRecord
  belongs_to :user
  belongs_to :category

  include OwnedReferences
  validates_owned :category

  # Enums
  enum :period, { monthly: 0, weekly: 1, yearly: 2 }

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :period, presence: true
  validates :start_date, presence: true
  validates :category_id, uniqueness: { scope: :user_id, message: :budget_taken }

  # Scopes
  scope :active, -> { where("start_date <= ?", Date.current) }

  # The period the budget counts now: the month (week, year) today is in, or
  # its first one while it has not started. It used to be the start date's
  # period for ever, so a monthly budget set in November showed November.
  def current_range(today = Date.current)
    day = [ start_date, today ].max
    case period
    when "weekly" then day.all_week
    when "yearly" then day.all_year
    else day.all_month
    end
  end

  def spent_amount
    user.transactions.expenses.by_category(category_id).where(transaction_date: current_range).sum(:converted_amount)
  end

  def remaining_amount
    amount - spent_amount
  end

  def progress_percentage
    return 0 if amount.zero?

    [ (spent_amount / amount * 100).round(1), 100 ].min
  end

  # What the site says next to the sums: over the limit it is over 100.
  # progress_percentage stays capped, as the API has always answered.
  def used_percentage
    return 0 if amount.zero?

    (spent_amount / amount * 100).round
  end

  def exceeded?
    spent_amount > amount
  end
end
