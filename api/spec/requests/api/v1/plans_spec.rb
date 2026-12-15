# frozen_string_literal: true

require "rails_helper"

# Budgets, goals and recurring operations through the API (the app's screens
# for them): another person's records are not found, and a record cannot
# point at another person's category or account.
RSpec.describe "Api::V1 budgets, goals and recurring operations", type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }
  let(:stranger) { create(:user) }
  let(:category) { create(:category, user: user, category_type: :expense) }
  let(:foreign_category) { create(:category, user: stranger, category_type: :expense) }

  it "asks for a session" do
    %w[/api/v1/budgets /api/v1/goals /api/v1/recurring_transactions].each do |path|
      get path
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe "budgets" do
    it "lists only the person's own" do
      create(:budget, user: user, category: category)
      create(:budget, user: stranger, category: foreign_category)

      get "/api/v1/budgets", headers: headers

      expect(json_response.map { |b| b["category"]["id"] }).to eq([ category.id ])
    end

    it "will not set a budget on another person's category" do
      expect do
        post "/api/v1/budgets", headers: headers, params: {
          budget: { category_id: foreign_category.id, amount: 1000, period: "monthly", start_date: Date.current }
        }
      end.not_to change(Budget, :count)
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "refuses a second budget on the same category" do
      create(:budget, user: user, category: category)
      post "/api/v1/budgets", headers: headers, params: {
        budget: { category_id: category.id, amount: 1000, period: "monthly", start_date: Date.current }
      }
      expect(response).to have_http_status(:unprocessable_content)
    end

    it "does not change or delete another person's" do
      budget = create(:budget, user: stranger, category: foreign_category, amount: 500)

      patch "/api/v1/budgets/#{budget.id}", headers: headers, params: { budget: { amount: 1 } }
      expect(response).to have_http_status(:not_found)
      delete "/api/v1/budgets/#{budget.id}", headers: headers
      expect(response).to have_http_status(:not_found)
      expect(budget.reload.amount).to eq(500)
    end

    it "changes the person's own" do
      budget = create(:budget, user: user, category: category, amount: 500)
      patch "/api/v1/budgets/#{budget.id}", headers: headers, params: { budget: { amount: 750, period: "yearly" } }
      expect(response).to have_http_status(:ok)
      expect(budget.reload).to have_attributes(amount: 750, period: "yearly")
    end
  end

  describe "goals" do
    it "lists only the person's own, amounts as numbers" do
      create(:goal, user: user, name: "Mine", target_amount: 1000, current_amount: 250)
      create(:goal, user: stranger, name: "Theirs")

      get "/api/v1/goals", headers: headers

      expect(json_response.map { |g| g["name"] }).to eq([ "Mine" ])
      expect(json_response.first).to include("target_amount" => 1000.0, "current_amount" => 250.0,
                                             "progress_percentage" => 25.0, "remaining_amount" => 750.0)
    end

    it "tops up the person's own goal by a positive amount only" do
      goal = create(:goal, user: user, target_amount: 1000, current_amount: 0)

      post "/api/v1/goals/#{goal.id}/add_amount", headers: headers, params: { amount: 0 }
      expect(response).to have_http_status(:unprocessable_content)
      post "/api/v1/goals/#{goal.id}/add_amount", headers: headers, params: { amount: -5 }
      expect(response).to have_http_status(:unprocessable_content)
      post "/api/v1/goals/#{goal.id}/add_amount", headers: headers, params: { amount: 300 }
      expect(response).to have_http_status(:ok)
      expect(goal.reload.current_amount).to eq(300)
    end

    it "does not top up, change or delete another person's" do
      goal = create(:goal, user: stranger, name: "Theirs", current_amount: 0)

      post "/api/v1/goals/#{goal.id}/add_amount", headers: headers, params: { amount: 100 }
      expect(response).to have_http_status(:not_found)
      patch "/api/v1/goals/#{goal.id}", headers: headers, params: { goal: { name: "Mine now" } }
      expect(response).to have_http_status(:not_found)
      delete "/api/v1/goals/#{goal.id}", headers: headers
      expect(response).to have_http_status(:not_found)
      expect(goal.reload).to have_attributes(name: "Theirs", current_amount: 0)
    end
  end

  describe "recurring operations" do
    let(:account) { create(:account, user: user) }

    it "will not point at another person's category or account" do
      foreign_account = create(:account, user: stranger)
      [ { category_id: foreign_category.id }, { category_id: category.id, account_id: foreign_account.id } ].each do |refs|
        expect do
          post "/api/v1/recurring_transactions", headers: headers, params: {
            recurring_transaction: { transaction_type: "expense", amount: 100, frequency: "monthly",
                                     next_date: Date.tomorrow, **refs }
          }
        end.not_to change(RecurringTransaction, :count)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    it "pauses and resumes the person's own" do
      recurring = create(:recurring_transaction, user: user, category: category, account: account)

      post "/api/v1/recurring_transactions/#{recurring.id}/toggle", headers: headers
      expect(json_response["is_active"]).to be(false)
      post "/api/v1/recurring_transactions/#{recurring.id}/toggle", headers: headers
      expect(json_response["is_active"]).to be(true)
      expect(json_response["amount"]).to be_a(Float)
    end

    it "does not toggle, change or delete another person's" do
      recurring = create(:recurring_transaction, user: stranger, category: foreign_category, amount: 100)

      post "/api/v1/recurring_transactions/#{recurring.id}/toggle", headers: headers
      expect(response).to have_http_status(:not_found)
      patch "/api/v1/recurring_transactions/#{recurring.id}", headers: headers,
                                                               params: { recurring_transaction: { amount: 1 } }
      expect(response).to have_http_status(:not_found)
      delete "/api/v1/recurring_transactions/#{recurring.id}", headers: headers
      expect(response).to have_http_status(:not_found)
      expect(recurring.reload).to have_attributes(amount: 100, is_active: true)
    end
  end
end
