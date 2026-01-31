# frozen_string_literal: true

FactoryBot.define do
  factory :budget do
    user
    category
    amount { 50_000 }
    currency { 'KZT' }
    period { :monthly }
    start_date { Date.current.beginning_of_month }

    after(:build) do |budget|
      if budget.category&.user_id.nil? && budget.user.present?
        budget.category = create(:category, user: budget.user, category_type: :expense)
      end
    end

    trait :weekly do
      period { :weekly }
      start_date { Date.current.beginning_of_week }
    end

    trait :yearly do
      period { :yearly }
      start_date { Date.current.beginning_of_year }
    end
  end
end
