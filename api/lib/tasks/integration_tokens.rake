# frozen_string_literal: true

# Keys that let a program add expenses for one person (IntegrationToken).
# The key is made on the owner's computer (hokage-watch: server/budget.py
# setup), which prints this command with its SHA-256: the key itself never
# comes here, nor into a shell history.
namespace :integration_tokens do
  desc "Let a program add expenses for a person: [telegram username, name, SHA-256 of the key]"
  task :add, %i[username name digest] => :environment do |_, args|
    username = args[:username].to_s.delete_prefix("@").downcase
    abort "Whose key? Give the Telegram username." if username.empty?

    users = User.where("lower(telegram_username) = ?", username).to_a
    abort "#{users.size} accounts have this Telegram username, expected 1." unless users.one?

    token = users.first.integration_tokens.create(name: args[:name], token_digest: args[:digest].to_s.downcase)
    abort token.errors.full_messages.to_sentence unless token.persisted?
    puts "Added key ##{token.id} (#{token.name})."
  end

  desc "All keys and when they were last used"
  task list: :environment do
    IntegrationToken.order(:id).each do |token|
      state = token.revoked_at ? "revoked #{token.revoked_at.to_date}" : "active"
      puts "##{token.id} #{token.name}: user #{token.user_id}, #{state}, last used #{token.last_used_at&.iso8601 || 'never'}"
    end
  end

  desc "Stop a key for good: [id]"
  task :revoke, [ :id ] => :environment do |_, args|
    IntegrationToken.find(args[:id]).revoke!
    puts "Revoked key ##{args[:id]}."
  end
end
