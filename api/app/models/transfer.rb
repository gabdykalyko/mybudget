# frozen_string_literal: true

class Transfer < ApplicationRecord
  belongs_to :user
  belongs_to :from_account, class_name: "Account"
  belongs_to :to_account, class_name: "Account"

  # Validations
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :transfer_date, presence: true
  validate :accounts_must_differ
  validate :accounts_belong_to_user
  validate :sufficient_balance, on: :create

  # Scopes
  scope :by_date_range, ->(start_date, end_date) { where(transfer_date: start_date..end_date) }
  scope :recent, -> { order(transfer_date: :desc, created_at: :desc) }

  # Callbacks
  before_save :store_previous_values
  after_create :update_account_balances_on_create
  after_update :update_account_balances_on_update
  after_destroy :revert_account_balances

  private

  def accounts_must_differ
    return unless from_account_id.present? && to_account_id.present?

    if from_account_id == to_account_id
      errors.add(:to_account, :same_account)
    end
  end

  def accounts_belong_to_user
    if from_account_id.present? && from_account&.user_id != user_id
      errors.add(:from_account, :not_users)
    end

    if to_account_id.present? && to_account&.user_id != user_id
      errors.add(:to_account, :not_users)
    end
  end

  # Only against the person's own account: someone else's balance is not
  # compared with anything (the answer would tell it).
  def sufficient_balance
    return unless from_account_id.present? && amount.present? && from_account&.user_id == user_id

    if from_account && from_account.balance < amount
      errors.add(:amount, :exceeds_balance)
    end
  end

  def store_previous_values
    @previous_amount = amount_was
    @previous_from_account_id = from_account_id_was
    @previous_to_account_id = to_account_id_was
  end

  def update_account_balances_on_create
    from_account.update_balance!(amount, :subtract)
    to_account.update_balance!(amount, :add)
  end

  def update_account_balances_on_update
    # Revert old balances
    if @previous_amount.present?
      old_from_account = Account.find_by(id: @previous_from_account_id)
      old_to_account = Account.find_by(id: @previous_to_account_id)

      old_from_account&.update_balance!(@previous_amount, :add)
      old_to_account&.update_balance!(@previous_amount, :subtract)
    end

    # Reload associations to get fresh balances
    from_account.reload
    to_account.reload

    # Apply new balances
    from_account.update_balance!(amount, :subtract)
    to_account.update_balance!(amount, :add)
  end

  def revert_account_balances
    from_account.update_balance!(amount, :add)
    to_account.update_balance!(amount, :subtract)
  end
end
