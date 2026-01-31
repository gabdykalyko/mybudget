# frozen_string_literal: true

FactoryBot.define do
  factory :account do
    user
    name { Faker::Bank.name }
    account_type { :card }
    balance { 100_000 }
    currency { 'KZT' }
    color { '#6366f1' }
    icon { 'credit-card' }

    trait :cash do
      account_type { :cash }
      icon { 'wallet' }
    end

    trait :card do
      account_type { :card }
      icon { 'credit-card' }
    end

    trait :savings do
      account_type { :savings }
      icon { 'piggy-bank' }
    end

    trait :investment do
      account_type { :investment }
      icon { 'trending-up' }
    end

    trait :empty do
      balance { 0 }
    end
  end
end
