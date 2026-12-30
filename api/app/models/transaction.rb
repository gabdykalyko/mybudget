# frozen_string_literal: true

class Transaction < ApplicationRecord
  belongs_to :user
  belongs_to :account, optional: true
  belongs_to :category

  include BalanceRowLock
  include OwnedReferences
  validates_owned :account

  # Enums
  enum :transaction_type, { expense: 0, income: 1 }

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :transaction_date, presence: true
  validates :transaction_type, presence: true
  validate :category_belongs_to_user

  # Scopes
  scope :by_date_range, ->(start_date, end_date) { where(transaction_date: start_date..end_date) }
  scope :by_category, ->(category_id) { where(category_id: category_id) }
  scope :by_currency, ->(currency) { where(currency: currency) }
  scope :expenses, -> { where(transaction_type: :expense) }
  scope :incomes, -> { where(transaction_type: :income) }
  scope :recent, -> { order(transaction_date: :desc, created_at: :desc) }
  scope :this_month, -> { by_date_range(Date.current.beginning_of_month, Date.current.end_of_month) }
  scope :this_year, -> { by_date_range(Date.current.beginning_of_year, Date.current.end_of_year) }

  # Callbacks
  before_save :convert_amount
  before_save :store_previous_values
  after_save :update_account_balance
  before_destroy :store_previous_values
  after_destroy :revert_account_balance

  private

  def category_belongs_to_user
    return unless category_id.present? && user_id.present?

    unless category && category.user_id == user_id
      errors.add(:category, :not_owned)
    end
  end

  def convert_amount
    # No conversion needed - only KZT supported
    self.converted_amount = amount
  end

  def store_previous_values
    @previous = (lock_stored_row if persisted?)
  end

  # Both sides come from the database: this object holds only what its request
  # read and changed.
  def update_account_balance
    changes = Hash.new(0)
    changes[@previous.account_id] -= balance_effect(@previous.amount, @previous.transaction_type) if @previous
    current = self.class.find(id)
    changes[current.account_id] += balance_effect(current.amount, current.transaction_type)
    Account.move_balances!(changes)
  end

  def revert_account_balance
    Account.move_balances!(@previous.account_id => -balance_effect(@previous.amount, @previous.transaction_type))
  end

  # What an operation does to its account's balance.
  def balance_effect(amt, type)
    type == "income" ? amt : -amt
  end
end
