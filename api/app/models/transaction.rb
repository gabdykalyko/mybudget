# frozen_string_literal: true

class Transaction < ApplicationRecord
  belongs_to :user
  belongs_to :account, optional: true
  belongs_to :category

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
  after_destroy :revert_account_balance

  private

  def category_belongs_to_user
    return unless category_id.present? && user_id.present?

    unless category && category.user_id == user_id
      errors.add(:category, "must belong to the same user")
    end
  end

  def convert_amount
    # No conversion needed - only KZT supported
    self.converted_amount = amount
  end

  def store_previous_values
    @previous_amount = amount_was
    @previous_transaction_type = transaction_type_was
    @previous_account_id = account_id_was
  end

  def update_account_balance
    # Revert old account balance if this is an update
    if @previous_amount.present? && persisted?
      revert_balance_for_account(@previous_account_id, @previous_amount, @previous_transaction_type)
    end

    # Apply new balance
    apply_balance_for_account(account_id, amount, transaction_type)
  end

  def revert_account_balance
    revert_balance_for_account(account_id, amount, transaction_type)
  end

  def apply_balance_for_account(acc_id, amt, type)
    return unless acc_id.present?

    acc = Account.find_by(id: acc_id)
    return unless acc

    if type == "income"
      acc.update_balance!(amt, :add)
    else
      acc.update_balance!(amt, :subtract)
    end
  end

  def revert_balance_for_account(acc_id, amt, type)
    return unless acc_id.present? && amt.present?

    acc = Account.find_by(id: acc_id)
    return unless acc

    if type == "income"
      acc.update_balance!(amt, :subtract)
    else
      acc.update_balance!(amt, :add)
    end
  end
end
