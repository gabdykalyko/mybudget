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
  validates :category_id, uniqueness: { scope: :user_id, message: 'already has a budget' }

  # Scopes
  scope :active, -> { where('start_date <= ?', Date.current) }

  def spent_amount
    date_range = case period
                 when 'monthly'
                   start_date.beginning_of_month..start_date.end_of_month
                 when 'weekly'
                   start_date.beginning_of_week..start_date.end_of_week
                 when 'yearly'
                   start_date.beginning_of_year..start_date.end_of_year
                 end

    user.transactions
        .expenses
        .by_category(category_id)
        .by_date_range(date_range.first, date_range.last)
        .sum(:converted_amount)
  end

  def remaining_amount
    amount - spent_amount
  end

  def progress_percentage
    return 0 if amount.zero?

    [(spent_amount / amount * 100).round(1), 100].min
  end

  def exceeded?
    spent_amount > amount
  end
end
