# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Accounts', type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/accounts' do
    context 'when authenticated' do
      before do
        create_list(:account, 3, user: user)
        create(:account) # another user's account
      end

      it 'returns user accounts' do
        get '/api/v1/accounts', headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_response.length).to eq(3)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/accounts'
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/accounts/:id' do
    let(:account) { create(:account, user: user) }

    context 'when authenticated' do
      it 'returns the account' do
        get "/api/v1/accounts/#{account.id}", headers: headers
        expect(response).to have_http_status(:ok)
        expect(json_response['id']).to eq(account.id)
      end

      it 'returns not found for another user account' do
        other_account = create(:account)
        get "/api/v1/accounts/#{other_account.id}", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe 'POST /api/v1/accounts' do
    let(:valid_params) do
      {
        account: {
          name: 'My Card',
          account_type: 'card',
          balance: 50_000,
          currency: 'KZT',
          color: '#6366f1',
          icon: 'credit-card'
        }
      }
    end

    context 'with valid params' do
      it 'creates a new account' do
        expect {
          post '/api/v1/accounts', params: valid_params, headers: headers
        }.to change(Account, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(json_response['name']).to eq('My Card')
      end
    end

    context 'with invalid params' do
      it 'returns errors' do
        post '/api/v1/accounts', params: { account: { name: '' } }, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
        expect(json_response['errors']).to be_present
      end
    end
  end

  describe 'PATCH /api/v1/accounts/:id' do
    let(:account) { create(:account, user: user, name: 'Old Name') }

    it 'updates the account' do
      patch "/api/v1/accounts/#{account.id}", params: { account: { name: 'New Name' } }, headers: headers
      expect(response).to have_http_status(:ok)
      expect(account.reload.name).to eq('New Name')
    end
  end

  describe 'DELETE /api/v1/accounts/:id' do
    let!(:account) { create(:account, user: user) }

    it 'deletes the account' do
      expect {
        delete "/api/v1/accounts/#{account.id}", headers: headers
      }.to change(Account, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end
  end
end
