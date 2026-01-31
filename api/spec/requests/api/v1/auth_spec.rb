# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Auth', type: :request do
  describe 'POST /api/v1/auth/sign_up' do
    let(:valid_params) do
      {
        user: {
          email: 'test@example.com',
          password: 'password123',
          password_confirmation: 'password123',
          name: 'Test User'
        }
      }
    end

    context 'with valid params' do
      it 'creates a new user' do
        expect {
          post '/api/v1/auth/sign_up', params: valid_params
        }.to change(User, :count).by(1)

        expect(response).to have_http_status(:created)
      end

      it 'returns token in response body' do
        post '/api/v1/auth/sign_up', params: valid_params
        expect(json_response['token']).to be_present
      end
    end

    context 'with invalid params' do
      it 'returns error for missing email' do
        post '/api/v1/auth/sign_up', params: { user: { password: 'password123', name: 'Test' } }
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns error for duplicate email' do
        create(:user, email: 'test@example.com')
        post '/api/v1/auth/sign_up', params: valid_params
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe 'POST /api/v1/auth/sign_in' do
    let!(:user) { create(:user, email: 'test@example.com', password: 'password123') }

    context 'with valid credentials' do
      it 'returns success' do
        post '/api/v1/auth/sign_in', params: { user: { email: 'test@example.com', password: 'password123' } }
        expect(response).to have_http_status(:ok)
      end

      it 'returns token in response body' do
        post '/api/v1/auth/sign_in', params: { user: { email: 'test@example.com', password: 'password123' } }
        expect(json_response['token']).to be_present
      end
    end

    context 'with invalid credentials' do
      it 'returns unauthorized for wrong password' do
        post '/api/v1/auth/sign_in', params: { user: { email: 'test@example.com', password: 'wrongpassword' } }
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns unauthorized for non-existent user' do
        post '/api/v1/auth/sign_in', params: { user: { email: 'nonexistent@example.com', password: 'password123' } }
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'DELETE /api/v1/auth/sign_out' do
    let(:user) { create(:user) }

    context 'when authenticated' do
      it 'signs out successfully' do
        delete '/api/v1/auth/sign_out', headers: auth_headers(user)
        expect(response).to have_http_status(:ok)
      end
    end

    context 'when not authenticated' do
      it 'still returns ok (endpoint does not require auth)' do
        delete '/api/v1/auth/sign_out'
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
