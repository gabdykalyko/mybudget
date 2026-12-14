# frozen_string_literal: true

class CreateBudgets < ActiveRecord::Migration[7.2]
  def change
    create_table :budgets do |t|
      t.references :user, null: false, foreign_key: true
      t.references :category, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :currency, null: false, default: 'KZT'
      t.integer :period, null: false, default: 0
      t.date :start_date, null: false

      t.timestamps
    end

    add_index :budgets, [ :user_id, :category_id ], unique: true
  end
end
