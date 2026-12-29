# frozen_string_literal: true

# The key of a program that adds expenses for one person (the voice server of
# the owner's watch). It opens only Api::V1::ImportsController; it is no
# session, and no other endpoint knows it.
#
# The key itself is made and kept on the owner's computer; here is only its
# SHA-256, which is enough for 32 random bytes (nothing to guess, unlike a
# password). Added, listed and revoked with lib/tasks/integration_tokens.rake.
class IntegrationToken < ApplicationRecord
  PREFIX = "budget_import_"
  FORMAT = /\A#{PREFIX}\h{64}\z/

  belongs_to :user

  validates :name, presence: true, length: { maximum: 50 }
  validates :token_digest, uniqueness: true, format: { with: /\A\h{64}\z/ }

  scope :active, -> { where(revoked_at: nil) }

  def self.digest(token)
    Digest::SHA256.hexdigest(token)
  end

  def self.authenticate(token)
    return unless FORMAT.match?(token.to_s)

    active.find_by(token_digest: digest(token))
  end

  # To the minute: enough to see whether a key is still in use.
  def touch_last_used
    update_columns(last_used_at: Time.current) if last_used_at.nil? || last_used_at < 1.minute.ago
  end

  def revoke!
    update!(revoked_at: Time.current) unless revoked_at
  end
end
