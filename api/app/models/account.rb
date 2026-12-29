# frozen_string_literal: true

class Account < ApplicationRecord
  belongs_to :user
  has_many :transactions, dependent: :nullify
  has_many :recurring_transactions, dependent: :nullify
  has_many :outgoing_transfers, class_name: "Transfer", foreign_key: "from_account_id", dependent: :destroy
  has_many :incoming_transfers, class_name: "Transfer", foreign_key: "to_account_id", dependent: :destroy

  # Enums
  enum :account_type, { cash: 0, card: 1, savings: 2, investment: 3 }

  # Validations
  validates :name, presence: true, length: { maximum: 50 }
  validates :balance, presence: true, numericality: true
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :color, presence: true, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: :hex_color }
  validates :icon, presence: true

  # Scopes
  scope :by_currency, ->(currency) { where(currency: currency) }

  # Default accounts data; names as in Category's defaults.
  DEFAULT_ACCOUNTS = [
    { key: :cash, account_type: :cash, icon: "wallet", color: "#22c55e" },
    { key: :kaspi, account_type: :card, icon: "credit-card", color: "#ef4444" },
    { key: :savings, account_type: :savings, icon: "piggy-bank", color: "#6366f1" }
  ].freeze

  def self.create_defaults_for_user(user, locale: :ru)
    DEFAULT_ACCOUNTS.each do |account|
      name = I18n.t("defaults.accounts.#{account[:key]}", locale: locale)
      user.accounts.create!(account.except(:key).merge(name: name, balance: 0, currency: "KZT"))
    end
  end

  def update_balance!(amount, operation)
    case operation
    when :add
      update!(balance: balance + amount)
    when :subtract
      update!(balance: balance - amount)
    end
  end
end
