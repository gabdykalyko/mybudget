# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Goals", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }

  path "/goals" do
    get "Savings goals, newest first" do
      tags "Goals"
      operationId "listGoals"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "every goal, with its progress" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Goal" }
        before do
          create(:goal, user: user, target_amount: 200_000, current_amount: 50_000)
          create(:goal, user: user, deadline: nil, icon: nil)
        end
        run_test! do
          goals = JSON.parse(response.body)
          expect(goals.last).to include("target_amount" => 200_000.0, "current_amount" => 50_000.0,
                                        "progress_percentage" => 25.0, "remaining_amount" => 150_000.0,
                                        "completed" => false)
        end
      end
    end

    post "Add a goal" do
      tags "Goals"
      operationId "createGoal"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { goal: { "$ref" => "#/components/schemas/GoalInput" } }, required: %w[goal]
      }

      response "201", "added" do
        schema "$ref" => "#/components/schemas/Goal"
        let(:body) do
          { goal: { name: "Отпуск", target_amount: 600_000, current_amount: 0, currency: "KZT",
                    deadline: (Date.current + 90).iso8601, color: "#0ea5e9", icon: "plane" } }
        end
        run_test!
      end

      response "422", "invalid" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { goal: { name: "", target_amount: 0, color: "blue" } } }
        run_test!
      end
    end
  end

  path "/goals/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:goal) { create(:goal, user: user) }
    let(:id) { goal.id }

    patch "Change a goal" do
      tags "Goals"
      operationId "updateGoal"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { goal: { "$ref" => "#/components/schemas/GoalInput" } }, required: %w[goal]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/Goal"
        let(:body) { { goal: { name: "Подушка", deadline: nil } } }
        run_test!
      end

      response "404", "not one of the person's" do
        schema "$ref" => "#/components/schemas/Error"
        let(:id) { create(:goal).id }
        let(:body) { { goal: { name: "Чужая" } } }
        run_test!
      end
    end

    delete "Delete a goal" do
      tags "Goals"
      operationId "deleteGoal"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted" do
        run_test!
      end
    end
  end

  path "/goals/{id}/add_amount" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:goal) { create(:goal, user: user, target_amount: 100_000, current_amount: 10_000) }
    let(:id) { goal.id }

    post "Top a goal up" do
      tags "Goals"
      operationId "topUpGoal"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { amount: { type: :number, minimum: 0, exclusiveMinimum: true } }, required: %w[amount]
      }

      response "200", "topped up" do
        schema "$ref" => "#/components/schemas/Goal"
        let(:body) { { amount: 5_000 } }
        run_test! do
          expect(JSON.parse(response.body)["current_amount"]).to eq(15_000.0)
        end
      end

      response "422", "the amount is not positive" do
        schema "$ref" => "#/components/schemas/Error"
        let(:body) { { amount: 0 } }
        run_test!
      end
    end
  end
end
