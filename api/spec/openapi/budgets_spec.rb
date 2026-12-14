# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Budgets", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }

  path "/budgets" do
    get "Budgets per category, with what is spent" do
      tags "Budgets"
      operationId "listBudgets"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "every budget" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Budget" }
        before do
          budget = create(:budget, user: user, category: create(:category, user: user), amount: 10_000)
          create(:transaction, user: user, category: budget.category, amount: 12_500)
        end
        run_test! do
          budget = JSON.parse(response.body).first
          expect(budget).to include("amount" => 10_000.0, "spent_amount" => 12_500.0,
                                    "progress_percentage" => 100.0, "exceeded" => true)
        end
      end
    end
  end
end
