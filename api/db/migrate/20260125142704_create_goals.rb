# frozen_string_literal: true

class CreateGoals < ActiveRecord::Migration[7.2]
  def change
    create_table :goals do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.decimal :target_amount, precision: 15, scale: 2, null: false
      t.decimal :current_amount, precision: 15, scale: 2, null: false, default: 0
      t.string :currency, null: false, default: 'KZT'
      t.date :deadline
      t.string :color, null: false, default: '#6366f1'
      t.string :icon, default: 'target'

      t.timestamps
    end

    # user_id index already created by references
  end
end
