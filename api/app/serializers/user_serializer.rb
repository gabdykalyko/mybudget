# frozen_string_literal: true

class UserSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :default_currency, :created_at, :telegram_username

  # Telegram-only accounts carry a placeholder address; never show it.
  attribute :email do |user|
    user.real_email? ? user.email : nil
  end

  attribute :telegram_linked do |user|
    user.telegram_id.present?
  end
end
