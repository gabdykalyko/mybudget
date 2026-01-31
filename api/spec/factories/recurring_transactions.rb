# frozen_string_literal: true

FactoryBot.define do
  factory :recurring_transaction do
    user
    category
    account { nil }
    transaction_type { :expense }
    amount { 5_000 }
    currency { 'KZT' }
    description { Faker::Lorem.sentence }
    next_date { Date.tomorrow }
    frequency { :monthly }
    is_active { true }

    after(:build) do |recurring|
      if recurring.category&.user_id.nil? && recurring.user.present?
        recurring.category = create(:category, user: recurring.user, category_type: recurring.transaction_type)
      end
    end

    trait :daily do
      frequency { :daily }
    end

    trait :weekly do
      frequency { :weekly }
    end

    trait :monthly do
      frequency { :monthly }
    end

    trait :yearly do
      frequency { :yearly }
    end

    trait :income do
      transaction_type { :income }
    end

    trait :inactive do
      is_active { false }
    end

    trait :due do
      next_date { Date.current }
    end
  end
end
