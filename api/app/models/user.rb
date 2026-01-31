# frozen_string_literal: true

class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::Denylist

  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  # Associations
  has_many :categories, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :budgets, dependent: :destroy
  has_many :recurring_transactions, dependent: :destroy
  has_many :goals, dependent: :destroy
  has_many :transfers, dependent: :destroy

  # Validations
  validates :name, presence: true, length: { maximum: 100 }
  validates :default_currency, presence: true, inclusion: { in: %w[KZT] }

  # Defaults
  after_initialize :set_defaults, if: :new_record?

  private

  def set_defaults
    self.default_currency ||= 'KZT'
  end
end
