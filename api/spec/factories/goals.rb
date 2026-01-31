# frozen_string_literal: true

FactoryBot.define do
  factory :goal do
    user
    name { Faker::Commerce.product_name }
    target_amount { 500_000 }
    current_amount { 0 }
    currency { 'KZT' }
    color { '#6366f1' }
    icon { 'target' }
    deadline { 6.months.from_now }

    trait :completed do
      current_amount { target_amount }
    end

    trait :half_complete do
      current_amount { target_amount / 2 }
    end

    trait :no_deadline do
      deadline { nil }
    end
  end
end
