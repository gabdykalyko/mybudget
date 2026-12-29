# frozen_string_literal: true

# A login request that the browser starts and the Telegram bot confirms.
#
# The browser makes up a random token (goes into the t.me deep link) and a secret (never
# leaves the browser except to us). Only whoever holds the secret can collect the session,
# so a forwarded or screenshotted link is useless on its own.
class TelegramLogin < ApplicationRecord
  TTL = 10.minutes
  TOKEN_FORMAT = /\A[A-Za-z0-9_-]{32}\z/
  PURPOSES = %w[login].freeze
  STATUSES = %w[pending confirmed rejected used].freeze

  belongs_to :user, optional: true

  validates :token, format: { with: TOKEN_FORMAT }, uniqueness: true
  validates :purpose, inclusion: { in: PURPOSES }
  validates :status, inclusion: { in: STATUSES }

  scope :live, -> { where("expires_at > ?", Time.current) }
  # Kept a day after they end, then deleted (PruneSignInsJob).
  scope :stale, -> { where(expires_at: ...1.day.ago) }

  def self.start!(token:, secret:, client_info: nil, locale: nil)
    raise ArgumentError, "secret too short" if secret.to_s.length < 32

    create!(token: token, poll_secret_digest: digest(secret),
            client_info: client_info.to_s.first(200), expires_at: TTL.from_now,
            locale: locale.presence_in(Localized::LOCALES.map(&:to_s)))
  end

  def self.digest(secret)
    OpenSSL::Digest::SHA256.hexdigest(secret.to_s)
  end

  def secret_matches?(secret)
    secret.present? && ActiveSupport::SecurityUtils.secure_compare(poll_secret_digest, self.class.digest(secret))
  end

  # Number matching: the screen that started the sign-in shows these two
  # digits and the bot offers them among decoys, so pressing "confirm" on a
  # link someone sent is not enough; the person must have the screen in front
  # of them. Derived from the token, so there is nothing more to store.
  def code
    digest = OpenSSL::HMAC.digest("SHA256", Rails.application.secret_key_base, "telegram-login-code:#{token}")
    (10 + (digest.unpack1("N") % 90)).to_s
  end

  def code_matches?(given)
    ActiveSupport::SecurityUtils.secure_compare(given.to_s, code)
  end

  # Two other codes for the bot's buttons, never the right one.
  def decoy_codes
    ((10..99).map(&:to_s) - [ code ]).sample(2)
  end

  # Collectable by the poll: confirmed in the bot, and still within its ten
  # minutes (a confirmed sign-in nobody collected does not wait for ever).
  def collectable?
    status == "confirmed" && !expired?
  end

  def expired?
    expires_at <= Time.current
  end

  def pending?
    status == "pending" && !expired?
  end
end
