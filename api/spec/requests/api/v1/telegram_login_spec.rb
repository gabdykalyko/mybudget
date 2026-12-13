# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Telegram login', type: :request do
  let(:sent) { [] }
  let(:token) { SecureRandom.alphanumeric(32) }
  let(:secret) { SecureRandom.alphanumeric(43) }
  let(:tg_user) { { 'id' => 777_001, 'first_name' => 'Айгерим', 'last_name' => 'Б', 'username' => 'aigerim' } }
  let(:webhook_headers) { { 'X-Telegram-Bot-Api-Secret-Token' => Telegram::Client.webhook_secret, 'CONTENT_TYPE' => 'application/json' } }

  before do
    allow(Telegram::Client).to receive(:configured?).and_return(true)
    allow(Telegram::Client).to receive(:bot_username).and_return('hokage_budget_bot')
    allow(Telegram::Client).to receive(:call) { |method, params = {}| sent << [method, params]; { 'ok' => true } }
  end

  def start_login(headers: {})
    post '/api/v1/auth/telegram', params: { token: token, secret: secret }.to_json,
                                  headers: { 'CONTENT_TYPE' => 'application/json' }.merge(headers)
  end

  def poll(with_secret: secret)
    get "/api/v1/auth/telegram/#{token}", headers: { 'X-Login-Secret' => with_secret }
  end

  def bot_update(update)
    post '/telegram/webhook', params: update.to_json, headers: webhook_headers
  end

  def press(verb, from: tg_user)
    bot_update('callback_query' => { 'id' => 'cb1', 'from' => from, 'data' => "#{verb}:#{token}",
                                     'message' => { 'message_id' => 5, 'chat' => { 'id' => from['id'] } } })
  end

  it 'reports whether the button is available' do
    get '/api/v1/auth/telegram/status'
    expect(json_response).to eq('enabled' => true, 'bot' => 'hokage_budget_bot')
  end

  it 'signs up a new person through the bot and hands out exactly one session' do
    start_login
    expect(response).to have_http_status(:created)
    expect(json_response['url']).to eq("https://t.me/hokage_budget_bot?start=login_#{token}")

    poll
    expect(json_response['status']).to eq('pending')

    bot_update('message' => { 'chat' => { 'id' => 777_001, 'type' => 'private' }, 'from' => tg_user, 'text' => "/start login_#{token}" })
    expect(sent.last[0]).to eq('sendMessage')
    expect(sent.last[1][:reply_markup][:inline_keyboard].flatten.map { |b| b[:callback_data] }).to eq(["ok:#{token}", "no:#{token}"])

    expect { press('ok') }.to change(User, :count).by(1)
    user = User.find_by(telegram_id: 777_001)
    expect(user.name).to eq('Айгерим Б')
    expect(user.categories).not_to be_empty

    poll
    expect(json_response['status']).to eq('confirmed')
    expect(json_response['user']['email']).to be_nil
    expect(json_response['user']['telegram_linked']).to be(true)
    get '/api/v1/user', headers: { 'Authorization' => "Bearer #{json_response['token']}" }
    expect(response).to have_http_status(:ok)

    poll
    expect(response).to have_http_status(:gone)
  end

  it 'logs an existing Telegram user into the same account' do
    existing = create(:user, telegram_id: 777_001)
    start_login
    expect { press('ok') }.not_to change(User, :count)
    poll
    expect(json_response['user']['id']).to eq(existing.id)
  end

  it 'gives nothing to someone who has the link but not the browser secret' do
    start_login
    press('ok')
    poll(with_secret: 'x' * 43)
    expect(response).to have_http_status(:gone)
    expect(json_response).not_to have_key('token')
  end

  it 'lets the person reject a login they did not start' do
    start_login
    press('no')
    poll
    expect(json_response['status']).to eq('rejected')
    expect(User.where(telegram_id: 777_001)).to be_empty
  end

  it 'expires after ten minutes' do
    start_login
    travel 11.minutes do
      press('ok')
      poll
      expect(json_response['status']).to eq('expired')
    end
  end

  it 'refuses new accounts while signup is closed' do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('ALLOW_SIGNUP').and_return('false')
    start_login
    expect { press('ok') }.not_to change(User, :count)
    poll
    expect(json_response['status']).to eq('rejected')
  end

  it 'ignores webhook calls without the secret' do
    start_login
    post '/telegram/webhook', params: { 'callback_query' => { 'data' => "ok:#{token}", 'from' => tg_user } }.to_json,
                              headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unauthorized)
    expect(TelegramLogin.find_by(token: token).status).to eq('pending')
  end

  it 'rejects malformed tokens and short secrets' do
    post '/api/v1/auth/telegram', params: { token: 'short', secret: secret }.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unprocessable_entity)
    post '/api/v1/auth/telegram', params: { token: token, secret: 'short' }.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unprocessable_entity)
  end

  describe 'linking Telegram to an email account' do
    let(:user) { create(:user) }

    def start_link
      post '/api/v1/user/telegram', params: { token: token, secret: secret }.to_json,
                                    headers: auth_headers(user).merge('CONTENT_TYPE' => 'application/json')
    end

    it 'links, then logs in through Telegram to the same account' do
      start_link
      expect(json_response['url']).to eq("https://t.me/hokage_budget_bot?start=link_#{token}")
      press('ok')
      poll
      expect(json_response['status']).to eq('linked')
      expect(user.reload.telegram_id).to eq(777_001)
    end

    it 'will not steal a Telegram already linked to someone else' do
      create(:user, telegram_id: 777_001)
      start_link
      press('ok')
      expect(user.reload.telegram_id).to be_nil
      expect(sent.last[1][:text]).to include('уже привязан')
    end

    it 'unlinks for email accounts but not for Telegram-only ones' do
      user.update!(telegram_id: 777_001)
      delete '/api/v1/user/telegram', headers: auth_headers(user)
      expect(user.reload.telegram_id).to be_nil

      tg_only = User.from_telegram!(tg_user)
      delete '/api/v1/user/telegram', headers: auth_headers(tg_only)
      expect(response).to have_http_status(:unprocessable_entity)
      expect(tg_only.reload.telegram_id).to eq(777_001)
    end
  end
end
