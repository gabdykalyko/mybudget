# frozen_string_literal: true

require 'rails_helper'

# Signing in is Telegram-only (see telegram_login_spec.rb). Password endpoints must be gone.
RSpec.describe 'Api::V1::Auth', type: :request do
  let(:user) { create(:user, password: 'password123') }

  it 'has no password sign in' do
    post '/api/v1/auth/sign_in', params: { user: { email: user.email, password: 'password123' } }
    expect(response).to have_http_status(:not_found)
    expect(response.headers['Authorization']).to be_nil
  end

  it 'has no sign up' do
    post '/api/v1/auth/sign_up', params: { user: { email: 'new@example.com', password: 'password123', name: 'N' } }
    expect(response).to have_http_status(:not_found)
    expect(User.find_by(email: 'new@example.com')).to be_nil
  end

  it 'has no password reset' do
    post '/api/v1/auth/password', params: { user: { email: user.email } }
    expect(response).to have_http_status(:not_found)
  end

  it 'signs out and revokes the token' do
    headers = auth_headers(user)
    delete '/api/v1/auth/sign_out', headers: headers
    expect(response).to have_http_status(:ok)

    get '/api/v1/user', headers: headers
    expect(response).to have_http_status(:unauthorized)
  end
end
