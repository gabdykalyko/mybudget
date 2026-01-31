# frozen_string_literal: true

class AccountSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :account_type, :currency, :color, :icon

  attribute :balance do |account|
    account.balance.to_f
  end
end

