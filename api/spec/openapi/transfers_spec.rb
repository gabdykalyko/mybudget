# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Transfers", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let!(:card) { create(:account, user: user, balance: 50_000) }
  let!(:cash) { create(:account, :cash, user: user, balance: 0) }

  path "/transfers" do
    get "Transfers between the person's accounts, newest first" do
      tags "Transfers"
      operationId "listTransfers"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :page, in: :query, schema: { type: :integer, minimum: 1 }, required: false
      parameter name: :per_page, in: :query, schema: { type: :integer, minimum: 1, maximum: 100 }, required: false,
                description: "20 when absent, at most 100"

      response "200", "a page" do
        schema type: :array, items: { "$ref" => "#/components/schemas/Transfer" }
        before { create(:transfer, user: user, from_account: card, to_account: cash) }
        run_test!
      end
    end

    post "Move money between two of the person's accounts" do
      tags "Transfers"
      operationId "createTransfer"
      consumes "application/json"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :body, in: :body, schema: {
        type: :object, additionalProperties: false,
        properties: { transfer: { "$ref" => "#/components/schemas/TransferInput" } }, required: %w[transfer]
      }

      response "201", "moved" do
        schema "$ref" => "#/components/schemas/Transfer"
        let(:body) do
          { transfer: { from_account_id: card.id, to_account_id: cash.id, amount: 5_000, currency: "KZT",
                        transfer_date: Date.current.iso8601 } }
        end
        run_test!
      end

      response "422", "the same account, or more than there is" do
        schema "$ref" => "#/components/schemas/Errors"
        let(:body) do
          { transfer: { from_account_id: card.id, to_account_id: card.id, amount: 5_000, currency: "KZT",
                        transfer_date: Date.current.iso8601 } }
        end
        run_test!
      end
    end
  end
end
