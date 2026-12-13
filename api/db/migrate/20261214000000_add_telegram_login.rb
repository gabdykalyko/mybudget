# frozen_string_literal: true

class AddTelegramLogin < ActiveRecord::Migration[7.2]
  def change
    add_column :users, :telegram_id, :bigint
    add_column :users, :telegram_username, :string
    add_index :users, :telegram_id, unique: true

    # One row per "Войти через Telegram" attempt: the browser polls it, the bot confirms it.
    create_table :telegram_logins do |t|
      t.string :token, null: false
      t.string :poll_secret_digest, null: false
      t.string :purpose, null: false, default: 'login'
      t.string :status, null: false, default: 'pending'
      t.references :user, foreign_key: { on_delete: :cascade }
      t.string :client_info
      t.datetime :expires_at, null: false
      t.timestamps
    end
    add_index :telegram_logins, :token, unique: true
  end
end
