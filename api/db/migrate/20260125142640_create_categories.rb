# frozen_string_literal: true

class CreateCategories < ActiveRecord::Migration[7.2]
  def change
    create_table :categories do |t|
      t.references :user, null: true, foreign_key: true
      t.string :name, null: false
      t.integer :category_type, null: false, default: 0
      t.string :color, null: false, default: '#6366f1'
      t.string :icon, default: 'circle'
      t.boolean :is_default, default: false

      t.timestamps
    end

    add_index :categories, [ :user_id, :category_type ]
  end
end
