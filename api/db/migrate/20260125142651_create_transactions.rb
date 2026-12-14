# frozen_string_literal: true

class CreateTransactions < ActiveRecord::Migration[7.2]
  def change
    create_table :transactions do |t|
      t.references :user, null: false, foreign_key: true
      t.references :account, null: true, foreign_key: true
      t.references :category, null: false, foreign_key: true
      t.integer :transaction_type, null: false, default: 0
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :currency, null: false, default: 'KZT'
      t.decimal :converted_amount, precision: 15, scale: 2
      t.string :description
      t.date :transaction_date, null: false

      t.timestamps
    end

    add_index :transactions, [ :user_id, :transaction_date ]
    add_index :transactions, [ :user_id, :category_id ]
  end
end
