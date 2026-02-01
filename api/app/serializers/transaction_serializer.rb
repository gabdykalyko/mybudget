# frozen_string_literal: true

class TransactionSerializer
  include JSONAPI::Serializer

  attributes :id, :transaction_type, :currency, :description, :transaction_date, :created_at

  attribute :amount do |transaction|
    transaction.amount.to_f
  end

  attribute :converted_amount do |transaction|
    transaction.converted_amount.to_f
  end

  attribute :cashback_amount do |transaction|
    transaction.cashback_amount&.to_f
  end

  attribute :category do |transaction|
    next nil unless transaction.category
    
    {
      id: transaction.category.id,
      name: transaction.category.name,
      color: transaction.category.color,
      icon: transaction.category.icon
    }
  end

  attribute :account do |transaction|
    next nil unless transaction.account

    {
      id: transaction.account.id,
      name: transaction.account.name,
      account_type: transaction.account.account_type,
      color: transaction.account.color
    }
  end
end

