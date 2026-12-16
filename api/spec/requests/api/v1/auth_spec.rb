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

  it 'signs out with a token that is not ours without failing or keeping anything' do
    unsigned = JWT.encode({ 'jti' => 'forged', 'sub' => user.id.to_s, 'scp' => 'api_v1_user' }, nil, 'none')

    [ 'Bearer abc.def.ghi', "Bearer #{unsigned}" ].each do |authorization|
      delete '/api/v1/auth/sign_out', headers: { 'Authorization' => authorization }
      expect(response).to have_http_status(:ok)
    end
    expect(JwtDenylist.count).to eq(0)
  end

  describe 'DELETE /api/v1/user/sessions (sign out everywhere)' do
    it 'ends every token of the person, the one asking too, and only theirs' do
      phone = auth_headers(user)
      tablet = auth_headers(user)
      someone = create(:user)
      theirs = auth_headers(someone)

      delete '/api/v1/user/sessions', headers: phone
      expect(response).to have_http_status(:no_content)

      [ phone, tablet ].each do |headers|
        get '/api/v1/user', headers: headers
        expect(response).to have_http_status(:unauthorized)
      end
      get '/api/v1/user', headers: theirs
      expect(response).to have_http_status(:ok)

      get '/api/v1/user', headers: auth_headers(user.reload)
      expect(response).to have_http_status(:ok)
    end

    # Tokens from before session_token existed carry no "sv" (User#jwt_current?).
    it 'keeps an older token without the session claim until the first revocation' do
      legacy = create(:user)
      legacy.update_columns(session_token: legacy.encrypted_password.first(29))
      payload = { 'sub' => legacy.id.to_s, 'scp' => 'api_v1_user', 'jti' => SecureRandom.uuid,
                  'iat' => Time.current.to_i, 'exp' => 1.day.from_now.to_i }
      headers = { 'Authorization' => "Bearer #{JWT.encode(payload, Warden::JWTAuth.config.secret, 'HS256')}" }

      get '/api/v1/user', headers: headers
      expect(response).to have_http_status(:ok)

      legacy.revoke_sessions!
      get '/api/v1/user', headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
