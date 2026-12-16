# frozen_string_literal: true

# What a person's sessions are signed with, so they can all be ended at once
# ("Выйти на всех устройствах", User#revoke_sessions!). The cookie session
# keeps it (Devise's authenticatable_salt) and every JWT carries a digest of
# it; changing it makes both stop working.
#
# Adds a column and fills it; nothing is dropped or rewritten. Existing users
# get what their cookie sessions already hold (Devise's default salt, the
# first 29 characters of encrypted_password), so nobody is signed out by the
# deploy; new users and every revocation get a random one.
class AddSessionTokenToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :session_token, :string
    execute "UPDATE users SET session_token = left(encrypted_password, 29)"
    change_column_null :users, :session_token, false
  end

  def down
    remove_column :users, :session_token
  end
end
