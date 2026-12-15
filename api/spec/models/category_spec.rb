# frozen_string_literal: true

require "rails_helper"

RSpec.describe Category, type: :model do
  let(:user) { create(:user) }
  let(:food) { create(:category, user: user, name: "Еда") }
  let(:coffee) { create(:category, user: user, name: "Кофе", parent: food) }

  describe "deleting" do
    it "keeps a category with operations, and says why" do
      create(:transaction, user: user, category: food, amount: 100)

      expect(food.destroy).to be false
      expect(food.errors[:base]).to include("has operations")
      expect(described_class.exists?(food.id)).to be true
    end

    it "keeps a category whose subcategory has operations (deleting it would take the subcategory along)" do
      create(:transaction, user: user, category: coffee, amount: 100)

      expect(food.destroy).to be false
      expect(described_class.exists?(coffee.id)).to be true
    end

    it "deletes an unused category with its subcategories" do
      coffee

      expect(food.destroy).to be_truthy
      expect(described_class.exists?(coffee.id)).to be false
    end
  end

  describe "parents" do
    it "refuses a parent of the other type, a nested one, and someone else's, by symbol" do
      salary = create(:category, user: user, category_type: :income)
      expect(build(:category, user: user, parent: salary).tap(&:valid?).errors.details[:parent]).to include(error: :other_type)
      expect(build(:category, user: user, parent: coffee).tap(&:valid?).errors.details[:parent]).to include(error: :nested)
      expect(build(:category, user: user, parent: create(:category)).tap(&:valid?).errors.details[:parent]).to include(error: :not_owned)
    end
  end
end
