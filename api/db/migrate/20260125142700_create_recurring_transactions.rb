# frozen_string_literal: true

class CreateRecurringTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :recurring_transactions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :account, null: true, foreign_key: true
      t.references :category, null: false, foreign_key: true
      t.integer :transaction_type, null: false, default: 0
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :currency, null: false, default: 'KZT'
      t.string :description
      t.integer :frequency, null: false, default: 0
      t.date :next_date, null: false
      t.boolean :is_active, default: true

      t.timestamps
    end

    add_index :recurring_transactions, [ :user_id, :is_active ]
  end
end
