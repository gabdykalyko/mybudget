# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Import", type: :request do
  let(:user) { create(:user) }
  let(:token) { "#{IntegrationToken::PREFIX}#{SecureRandom.hex(32)}" }
  let(:Authorization) { "Bearer #{token}" }
  let!(:account) { create(:account, user: user, name: "Kaspi Gold") }
  let!(:category) { create(:category, user: user, name: "Кафе") }
  let(:added) { create(:transaction, user: user, category: category, import_key: SecureRandom.hex(16)) }

  before { added }
  before { create(:integration_token, user: user, token: token) }

  added_schema = {
    type: :object, additionalProperties: false,
    properties: { id: { type: :integer }, today: { type: :number, description: "Today's expenses, tenge" } },
    required: %w[id today]
  }

  path "/import" do
    get "What an expense may point at, and today's sum" do
      tags "Import"
      operationId "importCatalog"
      produces "application/json"
      security [ { integration: [] } ]

      response "200", "names only, no balances" do
        named = ->(extra) do
          { type: :object, additionalProperties: false,
            properties: { id: { type: :integer }, name: { type: :string } }.merge(extra),
            required: %w[id name] + extra.keys.map(&:to_s) }
        end
        schema type: :object, additionalProperties: false,
               properties: {
                 currency: { type: :string, enum: %w[KZT] },
                 accounts: { type: :array, items: named.call(account_type: { type: :string, enum: %w[cash card savings investment] }) },
                 categories: { type: :array, items: named.call(parent_id: { type: :integer, nullable: true }) },
                 today: { type: :number },
                 recent: { type: :array, description: "Expenses added here in the last 30 days, the newest first",
                           items: { type: :object, additionalProperties: false,
                                    properties: { key: { type: :string }, category_id: { type: :integer } },
                                    required: %w[key category_id] } }
               },
               required: %w[currency accounts categories today recent]
        run_test!
      end

      response "401", "no key, or a revoked one" do
        schema "$ref" => "#/components/schemas/Error"
        let(:Authorization) { "Bearer x" }
        run_test!
      end
    end
  end

  path "/import/expenses" do
    post "Add an expense; the same key again adds nothing" do
      tags "Import"
      operationId "importExpense"
      consumes "application/json"
      produces "application/json"
      security [ { integration: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false, required: %w[expense],
        properties: {
          expense: {
            type: :object, additionalProperties: false,
            properties: {
              key: { type: :string, pattern: "^[0-9A-Za-z_-]{16,64}$" },
              amount: { type: :string, description: "Tenge" },
              category_id: { type: :integer },
              account_id: { type: :integer, nullable: true },
              description: { type: :string, nullable: true },
              date: { type: :string, format: :date }
            },
            required: %w[key amount category_id date]
          }
        }
      }
      let(:body) do
        { expense: { key: SecureRandom.hex(16), amount: "1500", category_id: category.id, account_id: account.id,
                     description: "Кофе", date: Date.current.iso8601 } }
      end

      response "201", "added" do
        schema added_schema
        run_test!
      end

      response "200", "added earlier with this key" do
        schema added_schema
        let(:body) { { expense: { key: added.import_key, amount: "1", category_id: category.id, date: Date.current.iso8601 } } }
        run_test!
      end

      response "422", "invalid" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) { { expense: { key: SecureRandom.hex(16), amount: "0", category_id: category.id, date: Date.current.iso8601 } } }
        run_test!
      end
    end
  end

  path "/import/expenses/{key}" do
    delete "Take back an expense added in the last 10 minutes" do
      tags "Import"
      operationId "undoImportedExpense"
      produces "application/json"
      security [ { integration: [] } ]
      parameter name: :key, in: :path, schema: { type: :string }
      let(:key) { added.import_key }

      response "200", "taken back" do
        schema type: :object, additionalProperties: false, properties: { today: { type: :number } }, required: %w[today]
        run_test!
      end

      response "404", "nothing with this key" do
        schema "$ref" => "#/components/schemas/Error"
        let(:key) { "0" * 32 }
        run_test!
      end

      response "409", "added too long ago" do
        schema "$ref" => "#/components/schemas/Error"
        before { added.update_columns(created_at: 1.hour.ago) }
        run_test!
      end
    end
  end
end
