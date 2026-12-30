# frozen_string_literal: true

require "rails_helper"

# The narrow door for a program that adds one person's expenses by voice.
RSpec.describe "Api::V1::Imports", type: :request do
  let(:user) { create(:user) }
  let(:token) { "#{IntegrationToken::PREFIX}#{SecureRandom.hex(32)}" }
  let!(:integration) { create(:integration_token, user: user, token: token) }
  let(:headers) { { "Authorization" => "Bearer #{token}" } }
  let(:account) { create(:account, user: user, name: "Kaspi Gold", balance: 100_000) }
  let(:category) { create(:category, user: user, name: "Кафе", category_type: :expense) }
  let(:key) { SecureRandom.hex(16) }
  let(:expense) do
    { key: key, account_id: account.id, category_id: category.id, amount: "1500.50",
      description: "Кофе", date: Date.current.iso8601 }
  end

  def add(**changes)
    post "/api/v1/import/expenses", params: { expense: expense.merge(changes) }, headers: headers, as: :json
  end

  describe "the key" do
    it "is required" do
      [ {}, { "Authorization" => "Bearer nonsense" },
        { "Authorization" => "Bearer #{IntegrationToken::PREFIX}#{'0' * 64}" } ].each do |wrong|
        get "/api/v1/import", headers: wrong
        expect(response).to have_http_status(:unauthorized)
      end
    end

    it "stops working once revoked" do
      integration.revoke!
      get "/api/v1/import", headers: headers
      expect(response).to have_http_status(:unauthorized)
    end

    it "opens nothing else" do
      transaction = create(:transaction, user: user, category: category)
      %w[user accounts categories transactions transfers budgets goals analytics/dashboard].each do |path|
        get "/api/v1/#{path}", headers: headers
        expect(response).to have_http_status(:unauthorized), path
      end
      delete "/api/v1/transactions/#{transaction.id}", headers: headers
      expect(response).to have_http_status(:unauthorized)
      expect(Transaction).to exist(transaction.id)
    end

    it "is not a session: a person's JWT does not open the import" do
      get "/api/v1/import", headers: auth_headers(user)
      expect(response).to have_http_status(:unauthorized)
    end

    it "is kept as a digest, with the time of its last use" do
      get "/api/v1/import", headers: headers
      expect(integration.reload.last_used_at).to be_present
      expect(integration.attributes.values.map(&:to_s)).not_to include(token)
    end

    it "goes with the account" do
      add
      user.erase!
      expect(IntegrationToken.count).to eq(0)
    end
  end

  describe "GET /api/v1/import" do
    it "names the person's own accounts and expense categories, and today's sum, without balances" do
      account
      category
      create(:category, user: user, category_type: :income)
      create(:account)
      create(:category)
      create(:transaction, user: user, category: category, amount: 700)
      create(:transaction, user: user, category: category, amount: 9_000, transaction_date: Date.yesterday)

      get "/api/v1/import", headers: headers

      expect(json_response).to eq(
        "currency" => "KZT",
        "accounts" => [ { "id" => account.id, "name" => "Kaspi Gold", "account_type" => "card" } ],
        "categories" => [ { "id" => category.id, "name" => "Кафе", "parent_id" => nil } ],
        "today" => 700.0,
        "recent" => []
      )
    end

    it "tells which category its own latest expenses have now, and nothing about the others" do
      add
      add(key: "b" * 32)
      corrected = create(:category, user: user, name: "Продукты", category_type: :expense)
      user.transactions.find_by(import_key: key).update!(category: corrected)
      create(:transaction, user: user, category: category)
      other = create(:user)
      create(:transaction, user: other, category: create(:category, user: other), import_key: "c" * 32)

      get "/api/v1/import", headers: headers
      expect(json_response["recent"]).to eq([ { "key" => "b" * 32, "category_id" => category.id },
                                              { "key" => key, "category_id" => corrected.id } ])

      travel(31.days) { get "/api/v1/import", headers: headers }
      expect(json_response["recent"]).to eq([])
    end
  end

  describe "POST /api/v1/import/expenses" do
    it "adds an expense and moves the balance" do
      expect { add }.to change(user.transactions.expenses, :count).by(1)

      expect(response).to have_http_status(:created)
      added = user.transactions.last
      expect(json_response).to eq("id" => added.id, "today" => 1500.5)
      expect(added).to have_attributes(amount: 1500.5, description: "Кофе", account_id: account.id, category_id: category.id)
      expect(account.reload.balance).to eq(98_499.5)
    end

    it "adds it once, however often it is sent" do
      add
      first = json_response["id"]
      expect { add }.not_to change(Transaction, :count)

      expect(response).to have_http_status(:ok)
      expect(json_response["id"]).to eq(first)
      expect(account.reload.balance).to eq(98_499.5)
    end

    it "adds it once when two requests meet" do
      add
      answers = [ nil, user.transactions.last ]
      allow_any_instance_of(Api::V1::ImportsController).to receive(:find_added) { answers.shift }
      expect { add }.not_to change(Transaction, :count)

      expect(response).to have_http_status(:ok)
      expect(account.reload.balance).to eq(98_499.5)
    end

    it "keeps the same key of two people apart" do
      other = create(:user)
      create(:transaction, user: other, category: create(:category, user: other), import_key: key)
      expect { add }.to change(user.transactions, :count).by(1)
    end

    it "refuses what is not the person's, or not an expense category" do
      [ { account_id: create(:account).id }, { category_id: create(:category).id }, { category_id: nil },
        { category_id: create(:category, user: user, category_type: :income).id } ].each do |wrong|
        expect { add(**wrong) }.not_to change(Transaction, :count)
        expect(response).to have_http_status(:unprocessable_content), wrong.inspect
      end
    end

    it "refuses a wrong amount, date or key" do
      [ { amount: 0 }, { amount: -5 }, { amount: "abc" }, { amount: nil }, { amount: 10**20 },
        { date: Date.tomorrow.iso8601 }, { date: 2.years.ago.to_date.iso8601 }, { date: "вчера" }, { date: nil },
        { key: nil }, { key: "short" }, { key: "a" * 65 } ].each do |wrong|
        expect { add(**wrong) }.not_to change(Transaction, :count)
        expect(response).to have_http_status(:unprocessable_content), wrong.inspect
      end
      [ {}, { expense: "x" }, { expense: [ 1 ] }, { expense: { key: { a: 1 }, amount: [ 5 ] } } ].each do |body|
        post "/api/v1/import/expenses", params: body, headers: headers, as: :json
        expect(response).to have_http_status(:unprocessable_content), body.inspect
      end
    end
  end

  describe "DELETE /api/v1/import/expenses/:key" do
    it "takes back what was just added, balance included" do
      add
      expect { delete "/api/v1/import/expenses/#{key}", headers: headers }.to change(Transaction, :count).by(-1)

      expect(json_response).to eq("today" => 0.0)
      expect(account.reload.balance).to eq(100_000)
      delete "/api/v1/import/expenses/#{key}", headers: headers
      expect(response).to have_http_status(:not_found)
    end

    it "refuses later" do
      add
      travel(described_undo + 1.minute) { delete "/api/v1/import/expenses/#{key}", headers: headers }

      expect(response).to have_http_status(:conflict)
      expect(Transaction.count).to eq(1)
    end

    it "does not reach another person's expense, nor one entered by hand" do
      other = create(:user)
      create(:transaction, user: other, category: create(:category, user: other), import_key: key)
      by_hand = create(:transaction, user: user, category: category)
      [ key, by_hand.id ].each do |wrong|
        delete "/api/v1/import/expenses/#{wrong}", headers: headers
        expect(response).to have_http_status(:not_found)
      end
      expect(Transaction.count).to eq(2)
    end

    it "says the same for one taken back by another request a moment before" do
      add
      allow_any_instance_of(Transaction).to receive(:destroy!).and_wrap_original do |destroy|
        Transaction.where(id: destroy.receiver.id).delete_all
        destroy.call
      end

      delete "/api/v1/import/expenses/#{key}", headers: headers

      expect(response).to have_http_status(:not_found)
      expect(response.parsed_body).to eq("error" => "Record not found")
    end

    def described_undo = Api::V1::ImportsController::UNDO_FOR
  end

  it "is limited by rate" do
    allow(Rails.cache).to receive(:increment).and_return(1_000)
    get "/api/v1/import", headers: headers
    expect(response).to have_http_status(:too_many_requests)
  end
end
