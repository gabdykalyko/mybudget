# frozen_string_literal: true

FactoryBot.define do
  factory :integration_token do
    transient { token { "#{IntegrationToken::PREFIX}#{SecureRandom.hex(32)}" } }

    user
    name { "Test" }
    token_digest { IntegrationToken.digest(token) }
  end
end
