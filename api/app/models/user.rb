# frozen_string_literal: true

class User < ApplicationRecord
  # Accounts are created through Telegram only (User.from_telegram!). database_authenticatable
  # stays because Devise needs a strategy module; nobody can sign in with the random password.
  devise :database_authenticatable, :validatable,
         :jwt_authenticatable, jwt_revocation_strategy: SessionRevocation

  # Associations
  has_many :categories, dependent: :destroy
  has_many :accounts, dependent: :destroy
  has_many :transactions, dependent: :destroy
  has_many :budgets, dependent: :destroy
  has_many :recurring_transactions, dependent: :destroy
  has_many :goals, dependent: :destroy
  has_many :transfers, dependent: :destroy

  has_many :telegram_logins, dependent: :delete_all
  has_many :integration_tokens, dependent: :delete_all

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
      integration_tokens.delete_all
      self.class.where(id: id).delete_all
    end
  end

  # Ends every session this person has, on every device: the cookie sessions
  # (Devise keeps authenticatable_salt in them and compares it on each
  # request) and the app's tokens (each carries a digest of it, checked by
  # SessionRevocation). The one asking is signed out too.
  def revoke_sessions!
    update_columns(session_token: self.class.new_session_token, updated_at: Time.current)
  end

  # What Devise keeps in the cookie session; a session holding another value
  # is nobody's.
  def authenticatable_salt
    session_token
  end

  # Merged by devise-jwt into every token issued for this person.
  def jwt_payload
    { "sv" => session_version }
  end

  # Whether a token was issued since the last revoke_sessions!.
  def jwt_current?(payload)
    version = payload["sv"]
    return ActiveSupport::SecurityUtils.secure_compare(version.to_s, session_version) if version

    # TODO(after 2026-12-24): drop this branch. Tokens issued before
    # session_token existed carry no "sv"; they live 7 days and stay good
    # until the person first ends all sessions (the migration gave everyone
    # Devise's old salt, which no revocation ever gives back).
    session_token == encrypted_password.to_s.first(29)
  end

  def self.new_session_token
    SecureRandom.hex(32)
  end

  def real_email?
    !email.to_s.end_with?("@#{PLACEHOLDER_EMAIL_DOMAIN}")
  end

  private

  def set_defaults
    self.default_currency ||= "KZT"
    self.session_token ||= self.class.new_session_token
  end

  # A digest, so the token (which its holder can read) does not carry the
  # value the cookie sessions are checked against.
  def session_version
    OpenSSL::HMAC.hexdigest("SHA256", Rails.application.secret_key_base, "jwt-session:#{session_token}").first(32)
  end
end
