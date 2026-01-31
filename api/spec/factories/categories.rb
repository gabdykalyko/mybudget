# frozen_string_literal: true

FactoryBot.define do
  factory :category do
    user
    name { Faker::Commerce.department }
    category_type { :expense }
    color { '#ef4444' }
    icon { 'circle' }
    is_default { false }

    trait :expense do
      category_type { :expense }
    end

    trait :income do
      category_type { :income }
    end

    trait :default do
      is_default { true }
      user { nil }
    end
  end
end
