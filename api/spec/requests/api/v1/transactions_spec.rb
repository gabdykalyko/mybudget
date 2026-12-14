# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Transactions', type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }
  let(:category) { create(:category, user: user, category_type: :expense) }
  let(:account) { create(:account, user: user, balance: 100_000) }

  describe 'GET /api/v1/transactions' do
    context 'when authenticated' do
      before do
        create_list(:transaction, 3, user: user, category: category)
      end

      it 'returns user transactions' do
        get '/api/v1/transactions', headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_response.length).to eq(3)
      end

      it 'filters by date range' do
        create(:transaction, user: user, category: category, transaction_date: 1.month.ago)

        get '/api/v1/transactions', params: {
          start_date: Date.current.beginning_of_month,
          end_date: Date.current.end_of_month
        }, headers: headers

        expect(json_response.length).to eq(3)
      end

      it 'filters by type' do
        income_cat = create(:category, user: user, category_type: :income)
        create(:transaction, user: user, category: income_cat, transaction_type: :income)

        get '/api/v1/transactions', params: { type: 'expense' }, headers: headers
        expect(json_response.length).to eq(3)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/transactions'
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/transactions/:id' do
    let(:transaction) { create(:transaction, user: user, category: category) }

    it 'returns the transaction' do
      get "/api/v1/transactions/#{transaction.id}", headers: headers
      expect(response).to have_http_status(:ok)
      expect(json_response['id']).to eq(transaction.id)
    end
  end

  describe 'POST /api/v1/transactions' do
    let(:valid_params) do
      {
        transaction: {
          account_id: account.id,
          category_id: category.id,
          transaction_type: 'expense',
          amount: 5_000,
          currency: 'KZT',
          description: 'Test transaction',
          transaction_date: Date.current.to_s
        }
      }
    end

    context 'with valid params' do
      it 'creates a new transaction' do
        expect {
          post '/api/v1/transactions', params: valid_params, headers: headers
        }.to change(Transaction, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it 'updates account balance' do
        post '/api/v1/transactions', params: valid_params, headers: headers
        expect(account.reload.balance.to_i).to eq(95_000)
      end
    end

    context 'with invalid params' do
      it 'returns errors for invalid amount' do
        invalid_params = valid_params.deep_merge(transaction: { amount: -100 })
        post '/api/v1/transactions', params: invalid_params, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'PATCH /api/v1/transactions/:id' do
    let(:transaction) { create(:transaction, user: user, category: category, account: account, amount: 10_000) }

    it 'updates the transaction' do
      patch "/api/v1/transactions/#{transaction.id}",
            params: { transaction: { description: 'Updated description' } },
            headers: headers
      expect(response).to have_http_status(:ok)
      expect(transaction.reload.description).to eq('Updated description')
    end
  end

  describe 'DELETE /api/v1/transactions/:id' do
    let!(:transaction) { create(:transaction, user: user, category: category, account: account, amount: 10_000) }

    it 'deletes the transaction' do
      expect {
        delete "/api/v1/transactions/#{transaction.id}", headers: headers
      }.to change(Transaction, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'reverts account balance' do
      initial_balance = account.reload.balance
      delete "/api/v1/transactions/#{transaction.id}", headers: headers
      expect(account.reload.balance.to_i).to eq(initial_balance.to_i + 10_000)
    end
  end
end
