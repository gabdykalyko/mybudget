# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Transactions", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let!(:account) { create(:account, user: user, balance: 100_000) }
  let!(:category) { create(:category, user: user, category_type: :expense) }
  let!(:transaction) do
    create(:transaction, user: user, category: category, account: account, amount: 2_500, cashback_amount: 50)
  end

  input = {
    type: :object, additionalProperties: false,
    properties: { transaction: { "$ref" => "#/components/schemas/TransactionInput" } }, required: %w[transaction]
  }

  path "/transactions" do
    get "Operations, newest first" do
      tags "Transactions"
      operationId "listTransactions"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :type, in: :query, schema: { type: :string, enum: %w[expense income] }, required: false
      parameter name: :account_id, in: :query, schema: { type: :integer }, required: false
      parameter name: :category_id, in: :query, schema: { type: :integer }, required: false
      parameter name: :start_date, in: :query, schema: { type: :string, format: :date }, required: false,
                description: "With end_date: only operations in between, both days included"
      parameter name: :end_date, in: :query, schema: { type: :string, format: :date }, required: false
      parameter name: :page, in: :query, schema: { type: :integer, minimum: 1 }, required: false
      parameter name: :per_page, in: :query, schema: { type: :integer, minimum: 1, maximum: 100 }, required: false,
                description: "20 when absent, at most 100"

      response "200", "a page" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Transaction" }
        let(:type) { "expense" }
        let(:account_id) { account.id }
        run_test!
      end
    end

    post "Record an expense or an income" do
      tags "Transactions"
      operationId "createTransaction"
      description "Moves the account's balance by the amount."
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: input

      response "201", "recorded" do
        schema "$ref" => "#/components/schemas/Transaction"
        let(:body) do
          { transaction: { amount: 1_200, transaction_type: "expense", category_id: category.id, account_id: account.id,
                           currency: "KZT", transaction_date: Date.current.iso8601, description: "Обед" } }
        end
        run_test!
      end

      response "422", "invalid" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { transaction: { amount: 0, transaction_type: "expense", category_id: category.id, currency: "KZT" } } }
        run_test!
      end
    end
  end

  path "/transactions/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:id) { transaction.id }

    patch "Change an operation" do
      tags "Transactions"
      operationId "updateTransaction"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: input

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/Transaction"
        let(:body) { { transaction: { amount: 3_000, description: nil, cashback_amount: nil } } }
        run_test!
      end

      response "404", "not one of the person's" do
        schema "$ref" => "#/components/schemas/Error"
        let(:stranger) { create(:user) }
        let(:id) { create(:transaction, user: stranger, category: create(:category, user: stranger)).id }
        let(:body) { { transaction: { amount: 1 } } }
        run_test!
      end
    end

    delete "Delete an operation" do
      tags "Transactions"
      operationId "deleteTransaction"
      description "Gives the amount back to the account."
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted" do
        run_test!
      end
    end
  end
end
