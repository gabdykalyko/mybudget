class AddCashbackToTransactions < ActiveRecord::Migration[7.2]
  def change
    add_column :transactions, :cashback_amount, :decimal, precision: 15, scale: 2
  end
end
