# frozen_string_literal: true

class RecurringTransaction < ApplicationRecord
  belongs_to :user
  belongs_to :account, optional: true
  belongs_to :category

  include OwnedReferences
  validates_owned :account, :category

  # Enums
  enum :transaction_type, { expense: 0, income: 1 }
  enum :frequency, { daily: 0, weekly: 1, monthly: 2, yearly: 3 }

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :next_date, presence: true
  validates :frequency, presence: true

  # Scopes
  scope :active, -> { where(is_active: true) }
  scope :due, -> { active.where("next_date <= ?", Date.current) }

  # Adds the operation that is due on next_date and moves next_date on, both or
  # neither. Holding the row: when another run got there first (or it was
  # paused or rescheduled since it was read), nothing is added and nil returned.
  def create_transaction!
    due = [ next_date, is_active ]

    with_lock do
      next unless [ next_date, is_active ] == due

      transaction = user.transactions.create!(
        account: account,
        category: category,
        transaction_type: transaction_type,
        amount: amount,
        currency: currency,
        description: description,
        transaction_date: next_date
      )

      update!(next_date: calculate_next_date)
      transaction
    end
  end

  private

  def calculate_next_date
    case frequency
    when "daily"
      next_date + 1.day
    when "weekly"
      next_date + 1.week
    when "monthly"
      next_date + 1.month
    when "yearly"
      next_date + 1.year
    end
  end
end
