# frozen_string_literal: true

# Keys for a program that adds expenses for one person (IntegrationToken,
# docs/decisions.md "A key of its own for adding expenses by voice"). Only
# adds: a table, and a nullable column that marks what such a program added.
class CreateIntegrationTokens < ActiveRecord::Migration[8.1]
  def change
    create_table :integration_tokens do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.string :token_digest, null: false, index: { unique: true }
      t.datetime :last_used_at
      t.datetime :revoked_at
      t.timestamps
    end

    add_column :transactions, :import_key, :string
    add_index :transactions, [ :user_id, :import_key ], unique: true, where: "import_key IS NOT NULL"
  end
end
