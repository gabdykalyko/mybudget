# frozen_string_literal: true

# The language of the page a sign-in was started on, so that someone new gets
# their categories and accounts in it (User.from_telegram!). Adds a nullable
# column; nothing is filled, dropped or rewritten.
class AddLocaleToTelegramLogins < ActiveRecord::Migration[8.1]
  def change
    add_column :telegram_logins, :locale, :string
  end
end
