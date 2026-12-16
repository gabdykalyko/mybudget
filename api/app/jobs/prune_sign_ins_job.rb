# frozen_string_literal: true

# Deletes what sign-in leaves behind once it can no longer matter: Telegram
# sign-ins a day after they ended (a device description and who confirmed
# it, kept no longer than needed) and denylisted tokens past their expiry (a
# token that old is refused anyway). Daily, config/recurring.yml.
class PruneSignInsJob < ApplicationJob
  queue_as :default

  def perform
    logins = TelegramLogin.stale.delete_all
    tokens = JwtDenylist.where(exp: ...Time.current).delete_all
    Rails.logger.info "[PruneSignIns] #{logins} sign-ins, #{tokens} revoked tokens deleted"
  end
end
