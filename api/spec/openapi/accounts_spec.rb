# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Accounts", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let!(:account) { create(:account, user: user, balance: 15_000) }

  path "/accounts" do
    get "The person's accounts" do
      tags "Accounts"
      operationId "listAccounts"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "by name" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Account" }
        run_test!
      end
    end

    post "Add an account" do
      tags "Accounts"
      operationId "createAccount"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { account: { "$ref" => "#/components/schemas/AccountInput" } }, required: %w[account]
      }

      response "201", "added" do
        schema "$ref" => "#/components/schemas/Account"
        let(:body) { { account: { name: "Kaspi", account_type: "card", balance: 0, currency: "KZT", color: "#ef4444", icon: "credit-card" } } }
        run_test!
      end

      response "422", "invalid" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { account: { name: "", account_type: "card", color: "red" } } }
        run_test!
      end
    end
  end

  path "/accounts/{id}" do
    parameter name: :id, in: :path, schema: { type: :integer }
    let(:id) { account.id }

    patch "Change an account" do
      tags "Accounts"
      operationId "updateAccount"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { account: { "$ref" => "#/components/schemas/AccountInput" } }, required: %w[account]
      }

      response "200", "changed" do
        schema "$ref" => "#/components/schemas/Account"
        let(:body) { { account: { name: "Наличные" } } }
        run_test!
      end

      response "404", "not one of the person's" do
        schema "$ref" => "#/components/schemas/Error"
        let(:id) { create(:account).id }
        let(:body) { { account: { name: "Чужой" } } }
        run_test!
      end
    end

    delete "Delete an account" do
      tags "Accounts"
      operationId "deleteAccount"
      security [ { bearer: [] }, { cookie: [] } ]

      response "204", "deleted; its operations stay, without an account" do
        run_test!
      end
    end
  end
end
