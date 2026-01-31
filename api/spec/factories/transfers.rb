# frozen_string_literal: true

FactoryBot.define do
  factory :transfer do
    user
    from_account { association :account, user: user }
    to_account { association :account, user: user }
    amount { 10_000 }
    currency { 'KZT' }
    description { Faker::Lorem.sentence }
    transfer_date { Date.current }
  end
end
