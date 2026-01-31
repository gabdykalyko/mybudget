# frozen_string_literal: true

class RecurringTransactionSerializer
  include JSONAPI::Serializer

  attributes :id, :transaction_type, :amount, :currency, :description,
             :frequency, :next_date, :is_active

  attribute :category do |recurring|
    {
      id: recurring.category.id,
      name: recurring.category.name,
      color: recurring.category.color,
      icon: recurring.category.icon
    }
  end

  attribute :account do |recurring|
    next nil unless recurring.account

    {
      id: recurring.account.id,
      name: recurring.account.name
    }
  end
end

