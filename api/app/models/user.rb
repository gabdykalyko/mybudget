# frozen_string_literal: true

class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::Denylist

  # Accounts are created through Telegram only (User.from_telegram!). database_authenticatable
  # stays because Devise needs a strategy module; nobody can sign in with the random password.
  devise :database_authenticatable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: JwtDenylist

  # Associations
  has_many :categories, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :budgets, dependent: :destroy
  has_many :recurring_transactions, dependent: :destroy
  has_many :goals, dependent: :destroy
  has_many :transfers, dependent: :destroy

  has_many :telegram_logins, dependent: :delete_all

  # Telegram-only accounts have no real email: Devise needs a unique one, so they get a
  # placeholder on the reserved .invalid TLD, which can never receive mail.
  PLACEHOLDER_EMAIL_DOMAIN = "telegram.invalid"

  # Validations
  validates :name, presence: true, length: { maximum: 100 }
  validates :telegram_id, uniqueness: true, allow_nil: true
  validates :default_currency, presence: true, inclusion: { in: %w[KZT] }

  # Defaults
  after_initialize :set_defaults, if: :new_record?

  def self.from_telegram!(from)
    find_by(telegram_id: from["id"]) || create!(
      telegram_id: from["id"],
      telegram_username: from["username"],
      name: [ from["first_name"], from["last_name"] ].compact.join(" ").presence || from["username"] || "Telegram",
      email: "tg#{from['id']}@#{PLACEHOLDER_EMAIL_DOMAIN}",
      password: Devise.friendly_token(32)
    ).tap do |user|
      Category.create_defaults_for_user(user)
      Account.create_defaults_for_user(user)
    end
  end

  # "Удалить аккаунт": everything the person ever entered, gone at once. Plain deletes in
  # dependency order: the model callbacks would recompute balances of accounts that are
  # about to disappear, and categories refuse to go while transactions point at them.
  def erase!
    transaction do
      [ transactions, transfers, recurring_transactions, budgets, goals, accounts ].each(&:delete_all)
      categories.update_all(parent_id: nil)
      categories.delete_all
      telegram_logins.delete_all
      self.class.where(id: id).delete_all
    end
  end

  def real_email?
    !email.to_s.end_with?("@#{PLACEHOLDER_EMAIL_DOMAIN}")
  end

  private

  def set_defaults
    self.default_currency ||= "KZT"
  end
end
