# frozen_string_literal: true

class CreateTransfers < ActiveRecord::Migration[7.2]
  def change
    create_table :transfers do |t|
      t.references :user, null: false, foreign_key: true
      t.references :from_account, null: false, foreign_key: { to_table: :accounts }
      t.references :to_account, null: false, foreign_key: { to_table: :accounts }
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :currency, default: 'KZT', null: false
      t.string :description
      t.date :transfer_date, null: false

      t.timestamps
    end

    add_index :transfers, :transfer_date
  end
end
