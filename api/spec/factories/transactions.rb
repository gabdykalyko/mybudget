# frozen_string_literal: true

FactoryBot.define do
  factory :transaction do
    user
    category
    account { nil }
    transaction_type { :expense }
    amount { Faker::Number.decimal(l_digits: 4, r_digits: 2) }
    currency { 'KZT' }
    converted_amount { amount }
    description { Faker::Lorem.sentence }
    transaction_date { Date.current }

    trait :expense do
      transaction_type { :expense }
    end

    trait :income do
      transaction_type { :income }
    end

    trait :with_account do
      account
    end

    after(:build) do |transaction|
      if transaction.category&.user_id.nil? && transaction.user.present?
        transaction.category = create(:category, user: transaction.user, category_type: transaction.transaction_type)
      end
    end
  end
end
