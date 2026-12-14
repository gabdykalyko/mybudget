# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Transfers', type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }
  let(:from_account) { create(:account, user: user, balance: 100_000) }
  let(:to_account) { create(:account, user: user, balance: 50_000) }

  describe 'GET /api/v1/transfers' do
    context 'when authenticated' do
      before do
        3.times do
          Transfer.create!(
            user: user,
            from_account: from_account,
            to_account: to_account,
            amount: 1_000,
            currency: 'KZT',
            transfer_date: Date.current
          )
        end
      end

      it 'returns user transfers' do
        get '/api/v1/transfers', headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_response.length).to eq(3)
      end

      it 'filters by date range' do
        Transfer.create!(
          user: user,
          from_account: from_account,
          to_account: to_account,
          amount: 1_000,
          currency: 'KZT',
          transfer_date: 1.month.ago
        )

        get '/api/v1/transfers', params: {
          start_date: Date.current.beginning_of_month,
          end_date: Date.current.end_of_month
        }, headers: headers

        expect(json_response.length).to eq(3)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/transfers'
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/transfers/:id' do
    let(:transfer) do
      Transfer.create!(
        user: user,
        from_account: from_account,
        to_account: to_account,
        amount: 10_000,
        currency: 'KZT',
        transfer_date: Date.current
      )
    end

    it 'returns the transfer' do
      get "/api/v1/transfers/#{transfer.id}", headers: headers
      expect(response).to have_http_status(:ok)
      expect(json_response['id']).to eq(transfer.id)
    end

    it 'returns not found for another user transfer' do
      other_user = create(:user)
      other_from = create(:account, user: other_user, balance: 50_000)
      other_to = create(:account, user: other_user)
      other_transfer = Transfer.create!(
        user: other_user,
        from_account: other_from,
        to_account: other_to,
        amount: 5_000,
        currency: 'KZT',
        transfer_date: Date.current
      )
      get "/api/v1/transfers/#{other_transfer.id}", headers: headers
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/transfers' do
    let(:valid_params) do
      {
        transfer: {
          from_account_id: from_account.id,
          to_account_id: to_account.id,
          amount: 20_000,
          currency: 'KZT',
          description: 'Test transfer',
          transfer_date: Date.current.to_s
        }
      }
    end

    context 'with valid params' do
      it 'creates a new transfer' do
        expect {
          post '/api/v1/transfers', params: valid_params, headers: headers
        }.to change(Transfer, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it 'updates both account balances' do
        post '/api/v1/transfers', params: valid_params, headers: headers

        expect(from_account.reload.balance.to_i).to eq(80_000)
        expect(to_account.reload.balance.to_i).to eq(70_000)
      end

      it 'returns the created transfer' do
        post '/api/v1/transfers', params: valid_params, headers: headers
        expect(json_response['amount']).to eq(20_000)
        expect(json_response['from_account']['id']).to eq(from_account.id)
        expect(json_response['to_account']['id']).to eq(to_account.id)
      end
    end

    context 'with invalid params' do
      it 'returns error for same account transfer' do
        invalid_params = valid_params.deep_merge(transfer: { to_account_id: from_account.id })
        post '/api/v1/transfers', params: invalid_params, headers: headers

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to include('To account must be different from source account')
      end

      it 'returns error for insufficient balance' do
        invalid_params = valid_params.deep_merge(transfer: { amount: 200_000 })
        post '/api/v1/transfers', params: invalid_params, headers: headers

        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to include('Amount exceeds available balance in source account')
      end

      it 'returns error for invalid amount' do
        invalid_params = valid_params.deep_merge(transfer: { amount: -100 })
        post '/api/v1/transfers', params: invalid_params, headers: headers

        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  describe 'PATCH /api/v1/transfers/:id' do
    let!(:transfer) do
      Transfer.create!(
        user: user,
        from_account: from_account,
        to_account: to_account,
        amount: 10_000,
        currency: 'KZT',
        transfer_date: Date.current
      )
    end

    it 'updates the transfer' do
      patch "/api/v1/transfers/#{transfer.id}",
            params: { transfer: { description: 'Updated description' } },
            headers: headers

      expect(response).to have_http_status(:ok)
      expect(transfer.reload.description).to eq('Updated description')
    end

    it 'updates account balances when amount changes' do
      # After initial transfer: from=90000, to=60000
      initial_from_balance = from_account.reload.balance.to_i
      initial_to_balance = to_account.reload.balance.to_i

      expect(initial_from_balance).to eq(90_000)
      expect(initial_to_balance).to eq(60_000)

      # Change amount from 10000 to 5000: should revert old (+10000/-10000) then apply new (-5000/+5000)
      patch "/api/v1/transfers/#{transfer.id}",
            params: { transfer: { amount: 5_000 } },
            headers: headers

      # Final: from=95000, to=55000
      expect(from_account.reload.balance.to_i).to eq(95_000)
      expect(to_account.reload.balance.to_i).to eq(55_000)
    end
  end

  describe 'DELETE /api/v1/transfers/:id' do
    let!(:transfer) do
      Transfer.create!(
        user: user,
        from_account: from_account,
        to_account: to_account,
        amount: 10_000,
        currency: 'KZT',
        transfer_date: Date.current
      )
    end

    it 'deletes the transfer' do
      expect {
        delete "/api/v1/transfers/#{transfer.id}", headers: headers
      }.to change(Transfer, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'reverts account balances' do
      # After initial transfer: from=90000, to=60000
      from_balance_after_transfer = from_account.reload.balance.to_i
      to_balance_after_transfer = to_account.reload.balance.to_i

      delete "/api/v1/transfers/#{transfer.id}", headers: headers

      expect(from_account.reload.balance.to_i).to eq(from_balance_after_transfer + 10_000)
      expect(to_account.reload.balance.to_i).to eq(to_balance_after_transfer - 10_000)
    end
  end
end
