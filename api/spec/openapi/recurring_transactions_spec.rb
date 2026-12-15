# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Recurring operations", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let(:category) { create(:category, user: user, category_type: :expense) }
  let(:account) { create(:account, user: user) }

  path "/recurring_transactions" do
    get "Recurring operations, the next one first" do
      tags "Recurring operations"
      operationId "listRecurringTransactions"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "every one, paused ones too" do
        schema type: :array, items: { "$ref" => "#/components/schemas/RecurringTransaction" }
        before do
          create(:recurring_transaction, user: user, category: category, account: account, amount: 120_000)
          create(:recurring_transaction, user: user, category: category, is_active: false, description: nil)
        end
        run_test! do
          expect(JSON.parse(response.body).map { |r| r["amount"] }).to include(120_000.0)
        end
      end
    end

    post "Add a recurring operation" do
      tags "Recurring operations"
      operationId "createRecurringTransaction"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { recurring_transaction: { "$ref" => "#/components/schemas/RecurringTransactionInput" } },
        required: %w[recurring_transaction]
      }

      response "201", "added" do
        schema "$ref" => "#/components/schemas/RecurringTransaction"
        let(:body) do
          { recurring_transaction: { transaction_type: "expense", amount: 9_990, currency: "KZT",
                                     category_id: category.id, account_id: account.id, frequency: "monthly",
                                     next_date: Date.tomorrow.iso8601, description: "Связь" } }
        end
        run_test!
      end

      response "422", "invalid, or a category or account that is not the person's" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) do
          { recurring_transaction: { transaction_type: "expense", amount: 100, category_id: create(:category).id,
                                     frequency: "monthly", next_date: Date.tomorrow.iso8601 } }
        end
        run_test!
      end
    end
  end

  path "/recurring_transactions/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:recurring) { create(:recurring_transaction, user: user, category: category) }
    let(:id) { recurring.id }

    patch "Change a recurring operation" do
      tags "Recurring operations"
      operationId "updateRecurringTransaction"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { recurring_transaction: { "$ref" => "#/components/schemas/RecurringTransactionInput" } },
        required: %w[recurring_transaction]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/RecurringTransaction"
        let(:body) { { recurring_transaction: { amount: 10_500, frequency: "weekly" } } }
        run_test!
      end

      response "404", "not one of the person's" do
        schema "$ref" => "#/components/schemas/Error"
        let(:id) { other = create(:user); create(:recurring_transaction, user: other, category: create(:category, user: other)).id }
        let(:body) { { recurring_transaction: { amount: 1 } } }
        run_test!
      end
    end

    delete "Delete a recurring operation" do
      tags "Recurring operations"
      operationId "deleteRecurringTransaction"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted; the operations it wrote stay" do
        run_test!
      end
    end
  end

  path "/recurring_transactions/{id}/toggle" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:recurring) { create(:recurring_transaction, user: user, category: category) }
    let(:id) { recurring.id }

    post "Pause or resume a recurring operation" do
      tags "Recurring operations"
      operationId "toggleRecurringTransaction"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "paused if it was on, resumed if it was paused" do
        schema "$ref" => "#/components/schemas/RecurringTransaction"
        run_test! do
          expect(JSON.parse(response.body)["is_active"]).to be(false)
        end
      end
    end
  end
end
