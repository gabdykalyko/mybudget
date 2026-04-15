# frozen_string_literal: true

class AddPerformanceIndexesToTransactions < ActiveRecord::Migration[7.2]
  def change
    # Composite index for common queries: filtering by date range and type
    add_index :transactions, [:user_id, :transaction_date, :transaction_type],
              name: 'idx_transactions_user_date_type'

    # Index for category analytics queries
    add_index :transactions, [:user_id, :category_id, :transaction_date],
              name: 'idx_transactions_user_category_date'
  end
end







