# frozen_string_literal: true

class CreateAccounts < ActiveRecord::Migration[7.2]
  def change
    create_table :accounts do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.integer :account_type, null: false, default: 0
      t.decimal :balance, precision: 15, scale: 2, null: false, default: 0
      t.string :currency, null: false, default: 'KZT'
      t.string :color, null: false, default: '#6366f1'
      t.string :icon, default: 'wallet'

      t.timestamps
    end

    # user_id index already created by references
  end
end
