# frozen_string_literal: true

class TransferSerializer
  include JSONAPI::Serializer

  attributes :id, :currency, :description, :transfer_date, :created_at

  attribute :amount do |transfer|
    transfer.amount.to_f
  end

  attribute :from_account do |transfer|
    next nil unless transfer.from_account

    {
      id: transfer.from_account.id,
      name: transfer.from_account.name,
      account_type: transfer.from_account.account_type,
      color: transfer.from_account.color
    }
  end

  attribute :to_account do |transfer|
    next nil unless transfer.to_account

    {
      id: transfer.to_account.id,
      name: transfer.to_account.name,
      account_type: transfer.to_account.account_type,
      color: transfer.to_account.color
    }
  end
end
