# frozen_string_literal: true

# A login (or account-link) request that the browser starts and the Telegram bot confirms.
#
# The browser makes up a random token (goes into the t.me deep link) and a secret (never
# leaves the browser except to us). Only whoever holds the secret can collect the session,
# so a forwarded or screenshotted link is useless on its own.
class TelegramLogin < ApplicationRecord
  TTL = 10.minutes
  TOKEN_FORMAT = /\A[A-Za-z0-9_-]{32}\z/
  PURPOSES = %w[login link].freeze
  STATUSES = %w[pending confirmed rejected used].freeze

  belongs_to :user, optional: true

  validates :token, format: { with: TOKEN_FORMAT }, uniqueness: true
  validates :purpose, inclusion: { in: PURPOSES }
  validates :status, inclusion: { in: STATUSES }
  validates :user, presence: true, if: -> { purpose == 'link' }

  scope :live, -> { where('expires_at > ?', Time.current) }

  def self.start!(token:, secret:, purpose: 'login', user: nil, client_info: nil)
    raise ArgumentError, 'secret too short' if secret.to_s.length < 32

    create!(token: token, poll_secret_digest: digest(secret), purpose: purpose, user: user,
            client_info: client_info.to_s.first(200), expires_at: TTL.from_now)
  end

  def self.digest(secret)
    OpenSSL::Digest::SHA256.hexdigest(secret.to_s)
  end

  def secret_matches?(secret)
    secret.present? && ActiveSupport::SecurityUtils.secure_compare(poll_secret_digest, self.class.digest(secret))
  end

  def expired?
    expires_at <= Time.current
  end

  def pending?
    status == 'pending' && !expired?
  end
end
