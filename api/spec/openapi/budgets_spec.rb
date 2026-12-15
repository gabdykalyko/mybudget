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

    post "Set a budget on an expense category" do
      tags "Budgets"
      operationId "createBudget"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { budget: { "$ref" => "#/components/schemas/BudgetInput" } }, required: %w[budget]
      }

      response "201", "set" do
        schema "$ref" => "#/components/schemas/Budget"
        let(:category) { create(:category, user: user, category_type: :expense) }
        let(:body) do
          { budget: { category_id: category.id, amount: 80_000, currency: "KZT", period: "monthly",
                      start_date: Date.current.beginning_of_month.iso8601 } }
        end
        run_test!
      end

      response "422", "invalid, or the category already has a budget" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { budget: { amount: 0, period: "monthly" } } }
        run_test!
      end
    end
  end

  path "/budgets/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:budget) { create(:budget, user: user, category: create(:category, user: user), amount: 10_000) }
    let(:id) { budget.id }

    patch "Change a budget" do
      tags "Budgets"
      operationId "updateBudget"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { budget: { "$ref" => "#/components/schemas/BudgetInput" } }, required: %w[budget]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/Budget"
        let(:body) { { budget: { amount: 120_000, period: "weekly" } } }
        run_test!
      end

      response "404", "not one of the person's" do
        schema "$ref" => "#/components/schemas/Error"
        let(:id) { other = create(:user); create(:budget, user: other, category: create(:category, user: other)).id }
        let(:body) { { budget: { amount: 1 } } }
        run_test!
      end
    end

    delete "Delete a budget" do
      tags "Budgets"
      operationId "deleteBudget"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted" do
        run_test!
      end
    end
  end
end
