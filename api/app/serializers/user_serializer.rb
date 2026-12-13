# frozen_string_literal: true

class UserSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :default_currency, :created_at, :telegram_username
end
