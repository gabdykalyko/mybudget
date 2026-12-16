# frozen_string_literal: true

require 'rails_helper'

# The web signs in with the Rails session cookie, the phone with a JWT
# (docs/decisions.md, "The web signs in with a cookie, the phone with a
# token"). A cookie is sent by the browser on its own, so every request it
# signs in needs the session's CSRF token; a Bearer request does not.
RSpec.describe 'Cookie session', type: :request do
  let(:token) { SecureRandom.alphanumeric(32) }
  let(:secret) { SecureRandom.alphanumeric(43) }
  let(:user) { create(:user, name: 'Айгерим') }

  before do
    allow(Telegram::Client).to receive(:configured?).and_return(true)
    allow(Telegram::Client).to receive(:bot_username).and_return('hokage_budget_bot')
  end

  def csrf_token
    get '/api/v1/auth/csrf'
    json_response['csrf_token']
  end

  def confirm_login
    TelegramLogin.start!(token: token, secret: secret)
    TelegramLogin.find_by(token: token).update!(status: 'confirmed', user: user)
  end

  def session_poll(csrf:, with_secret: secret)
    headers = { 'X-Login-Secret' => with_secret }
    headers['X-CSRF-Token'] = csrf if csrf
    post "/api/v1/auth/telegram/#{token}/session", headers: headers
  end

  # Signs this test's browser in, and returns the session's CSRF token.
  def sign_in_with_cookie
    confirm_login
    session_poll(csrf: csrf_token)
    expect(response).to have_http_status(:ok)
    json_response['csrf_token']
  end

  it 'signs the browser in with an httpOnly, Lax cookie and hands out no token' do
    confirm_login
    session_poll(csrf: csrf_token)

    expect(response).to have_http_status(:ok)
    expect(json_response).to include('status' => 'confirmed')
    expect(json_response['user']).to include('name' => 'Айгерим')
    expect(json_response).not_to have_key('token')
    expect(json_response['csrf_token']).to be_present
    expect(response.headers['Authorization']).to be_nil

    cookie = Array(response.headers['Set-Cookie']).join("\n")
    expect(cookie).to include('_budget_session=')
    expect(cookie).to match(/httponly/i)
    expect(cookie).to match(/samesite=lax/i)

    get '/api/v1/user'
    expect(response).to have_http_status(:ok)
    expect(json_response['name']).to eq('Айгерим')
  end

  it 'hands the session out once' do
    csrf = sign_in_with_cookie
    session_poll(csrf: csrf)
    expect(response).to have_http_status(:gone)
  end

  it 'refuses the cookie poll without a CSRF token (login CSRF)' do
    confirm_login
    session_poll(csrf: nil)

    expect(response).to have_http_status(:unprocessable_content)
    expect(json_response['code']).to eq('invalid_csrf')
    expect(TelegramLogin.find_by(token: token).status).to eq('confirmed')
  end

  it 'treats a wrong secret like an unknown sign-in' do
    confirm_login
    session_poll(csrf: csrf_token, with_secret: 'x' * 43)
    expect(response).to have_http_status(:gone)

    get '/api/v1/user'
    expect(response).to have_http_status(:unauthorized)
  end

  it 'starts a fresh session on sign-in, so a planted one is useless' do
    get '/api/v1/auth/csrf'
    before = Array(response.headers['Set-Cookie']).join[/_budget_session=([^;]+)/, 1]
    confirm_login
    session_poll(csrf: json_response['csrf_token'])
    after = Array(response.headers['Set-Cookie']).join[/_budget_session=([^;]+)/, 1]
    expect(after).to be_present
    expect(after).not_to eq(before)
  end

  it 'refuses a change signed in by the cookie without the CSRF token' do
    sign_in_with_cookie
    patch '/api/v1/user', params: { user: { name: 'Чужой' } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json_response['code']).to eq('invalid_csrf')
    expect(user.reload.name).to eq('Айгерим')
  end

  it 'accepts a change signed in by the cookie with the CSRF token' do
    csrf = sign_in_with_cookie
    patch '/api/v1/user', params: { user: { name: 'Айгерим Б' } }, headers: { 'X-CSRF-Token' => csrf }

    expect(response).to have_http_status(:ok)
    expect(user.reload.name).to eq('Айгерим Б')
  end

  it 'asks for the CSRF token when a Bearer header rides along with the cookie' do
    sign_in_with_cookie
    patch '/api/v1/user', params: { user: { name: 'Чужой' } }, headers: { 'Authorization' => 'Bearer anything' }

    expect(response).to have_http_status(:unprocessable_content)
    expect(json_response['code']).to eq('invalid_csrf')
    expect(user.reload.name).to eq('Айгерим')
  end

  it 'keeps Bearer requests free of CSRF' do
    patch '/api/v1/user', params: { user: { name: 'С телефона' } }, headers: auth_headers(user)
    expect(response).to have_http_status(:ok)
    expect(user.reload.name).to eq('С телефона')
  end

  it 'still gives the phone a JWT from its own poll' do
    confirm_login
    get "/api/v1/auth/telegram/#{token}", headers: { 'X-Login-Secret' => secret }

    expect(json_response['token']).to be_present
    expect(Array(response.headers['Set-Cookie']).join).not_to include('_budget_session=')
  end

  it 'ends the cookie session on sign out' do
    csrf = sign_in_with_cookie
    delete '/api/v1/auth/sign_out', headers: { 'X-CSRF-Token' => csrf }
    expect(response).to have_http_status(:ok)

    get '/api/v1/user'
    expect(response).to have_http_status(:unauthorized)
  end

  describe 'signing out everywhere' do
    def session_cookie
      cookies['_budget_session']
    end

    it 'leaves a copied cookie alive after a plain sign-out, and kills it with DELETE /user/sessions' do
      csrf = sign_in_with_cookie
      copy = session_cookie
      delete '/api/v1/auth/sign_out', headers: { 'X-CSRF-Token' => csrf }

      cookies['_budget_session'] = copy
      get '/api/v1/user'
      expect(response).to have_http_status(:ok) # a stateless cookie: why "everywhere" exists

      delete '/api/v1/user/sessions', headers: { 'X-CSRF-Token' => csrf }
      expect(response).to have_http_status(:no_content)

      cookies['_budget_session'] = copy
      get '/api/v1/user'
      expect(response).to have_http_status(:unauthorized)
    end

    it "ends the phone's token too" do
      csrf = sign_in_with_cookie
      phone = auth_headers(user)
      get '/api/v1/user', headers: phone
      expect(response).to have_http_status(:ok)

      delete '/api/v1/user/sessions', headers: { 'X-CSRF-Token' => csrf }

      get '/api/v1/user', headers: phone
      expect(response).to have_http_status(:unauthorized)
    end

    it 'needs the CSRF token' do
      sign_in_with_cookie
      expect { delete '/api/v1/user/sessions' }.not_to change { user.reload.session_token }
      expect(response).to have_http_status(:unprocessable_content)
    end
  end

  it 'ends a cookie session 30 days after its sign-in, however often it is used' do
    sign_in_with_cookie
    travel 29.days
    get '/api/v1/user'
    expect(response).to have_http_status(:ok)

    travel 2.days
    get '/api/v1/user'
    expect(response).to have_http_status(:unauthorized)
  end

  it 'ends the cookie session when the account is deleted' do
    csrf = sign_in_with_cookie
    delete '/api/v1/user', headers: { 'X-CSRF-Token' => csrf }
    expect(response).to have_http_status(:no_content)
    expect(User.exists?(user.id)).to be(false)

    get '/api/v1/user'
    expect(response).to have_http_status(:unauthorized)
  end

  it "keeps another person's records out of reach of the cookie too" do
    sign_in_with_cookie
    stranger = create(:user)
    account = create(:account, user: stranger)

    get "/api/v1/accounts/#{account.id}"
    expect(response).to have_http_status(:not_found)
  end
end
