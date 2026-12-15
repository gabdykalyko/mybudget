# frozen_string_literal: true

require "rails_helper"

RSpec.describe Budget, type: :model do
  let(:user) { create(:user) }
  let(:food) { create(:category, user: user) }

  def spend(amount, on)
    create(:transaction, user: user, category: food, amount: amount, transaction_date: on)
  end

  it "counts what was spent this month, not in the month it was set up" do
    travel_to Date.new(2026, 12, 15) do
      budget = create(:budget, user: user, category: food, amount: 60_000, period: :monthly, start_date: Date.new(2026, 10, 1))
      spend(50_000, Date.new(2026, 10, 5))
      spend(12_000, Date.new(2026, 12, 3))

      expect(budget.spent_amount).to eq 12_000
      expect(budget.remaining_amount).to eq 48_000
      expect(budget.progress_percentage).to eq 20
      expect(budget).not_to be_exceeded
    end
  end

  it "counts a week from Monday and a year, and the first period while it has not started" do
    travel_to Date.new(2026, 12, 16) do # a Wednesday
      spend(1_000, Date.new(2026, 12, 14))
      spend(2_000, Date.new(2026, 12, 13))
      spend(4_000, Date.new(2027, 1, 10))

      expect(build(:budget, user: user, category: food, period: :weekly, start_date: Date.new(2026, 1, 1)).spent_amount).to eq 1_000
      expect(build(:budget, user: user, category: food, period: :yearly, start_date: Date.new(2026, 1, 1)).spent_amount).to eq 3_000
      expect(build(:budget, user: user, category: food, period: :monthly, start_date: Date.new(2027, 1, 1)).spent_amount).to eq 4_000
    end
  end
end
