# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "Analytics", type: :request do
  let(:user) { create(:user) }
  let(:Authorization) { auth_headers(user)["Authorization"] }
  let!(:account) { create(:account, user: user, balance: 0) }

  before do
    parent = create(:category, user: user, name: "Еда")
    child = create(:category, user: user, name: "Кафе", parent: parent)
    create(:transaction, user: user, category: parent, account: account, amount: 4_000)
    create(:transaction, user: user, category: child, account: account, amount: 1_000, cashback_amount: 10)
    salary = create(:category, :income, user: user, name: "Зарплата")
    create(:transaction, :income, user: user, category: salary, account: account, amount: 300_000)
  end

  path "/analytics/dashboard" do
    get "The home screen: balance, this month, the latest operations" do
      tags "Analytics"
      operationId "getDashboard"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]

      response "200", "the numbers" do
        schema "$ref" => "#/components/schemas/Dashboard"
        run_test!
      end
    end
  end

  path "/analytics/by_category" do
    get "Totals per category over a period" do
      tags "Analytics"
      operationId "getByCategory"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :type, in: :query, schema: { type: :string, enum: %w[expense income] }, required: false,
                description: "expense when absent"
      parameter name: :start_date, in: :query, schema: { type: :string, format: :date }, required: false,
                description: "The start of this month when absent"
      parameter name: :end_date, in: :query, schema: { type: :string, format: :date }, required: false,
                description: "The end of this month when absent"
      parameter name: :account_id, in: :query, schema: { type: :integer }, required: false

      response "200", "largest first" do
        schema "$ref" => "#/components/schemas/CategoryBreakdown"
        run_test! do
          expect(JSON.parse(response.body)["total"]).to eq 5_000.0
        end
      end
    end
  end

  path "/analytics/by_period" do
    get "Income and expense per period, oldest first" do
      tags "Analytics"
      operationId "getByPeriod"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :period, in: :query, schema: { type: :string, enum: %w[daily weekly monthly yearly] },
                required: false, description: "monthly when absent"
      parameter name: :months, in: :query, schema: { type: :integer, minimum: 1, maximum: 36 }, required: false,
                description: "How many months, for monthly; 6 when absent, at most 36"
      parameter name: :account_id, in: :query, schema: { type: :integer }, required: false

      response "200", "one entry per period" do
        schema type: :array, items: { "$ref" => "#/components/schemas/PeriodAmount" }
        let(:months) { 3 }
        run_test! do
          expect(JSON.parse(response.body).size).to eq 3
        end
      end
    end
  end

  path "/analytics/summary" do
    get "Income, expense, cashback and what is left over a period" do
      tags "Analytics"
      operationId "getSummary"
      produces "application/json"
      security [ { bearer: [] }, { cookie: [] } ]
      parameter name: :start_date, in: :query, schema: { type: :string, format: :date }, required: false,
                description: "The start of this month when absent"
      parameter name: :end_date, in: :query, schema: { type: :string, format: :date }, required: false,
                description: "The end of this month when absent"

      response "200", "the totals" do
        schema "$ref" => "#/components/schemas/Summary"
        run_test! do
          expect(JSON.parse(response.body)).to include("income" => 300_000.0, "expense" => 5_000.0, "cashback" => 10.0)
        end
      end
    end
  end
end
