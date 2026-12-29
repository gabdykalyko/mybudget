# frozen_string_literal: true

class Transfer < ApplicationRecord
  belongs_to :user
  belongs_to :from_account, class_name: "Account"
  belongs_to :to_account, class_name: "Account"

  include BalanceRowLock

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
  before_destroy :store_previous_values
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
  # Both rows are held until the transfer is saved (validation runs in the
  # save's transaction), so another cannot spend the same money meanwhile; in
  # id order, as move_balances!. NO KEY: an operation being added at the same
  # moment only refers to the account and need not wait.
  def sufficient_balance
    return unless from_account_id.present? && amount.present? && from_account&.user_id == user_id

    held = Account.where(id: [ from_account_id, to_account_id ], user_id: user_id).order(:id).lock("FOR NO KEY UPDATE").to_a
    from = held.find { |account| account.id == from_account_id }
    if from && from.balance < amount
      errors.add(:amount, :exceeds_balance)
    end
  end

  def store_previous_values
    @previous = (lock_stored_row if persisted?)
  end

  def update_account_balances_on_create
    Account.move_balances!(balance_effects(self))
  end

  # Both sides come from the database, as in Transaction.
  def update_account_balances_on_update
    changes = Hash.new(0)
    balance_effects(@previous).each { |id, delta| changes[id] -= delta }
    balance_effects(self.class.find(id)).each { |id, delta| changes[id] += delta }
    Account.move_balances!(changes)
  end

  def revert_account_balances
    Account.move_balances!(balance_effects(@previous).transform_values(&:-@))
  end

  def balance_effects(transfer)
    { transfer.from_account_id => -transfer.amount, transfer.to_account_id => transfer.amount }
  end
end
