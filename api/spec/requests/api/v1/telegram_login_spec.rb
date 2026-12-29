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
    allow(Telegram::Client).to receive(:call) { |method, params = {}| sent << [ method, params ]; { 'ok' => true } }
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

  # "ok" presses the right code unless told otherwise (number matching).
  def press(verb, from: tg_user, code: :right)
    data = "#{verb}:#{token}"
    data += ":#{code == :right ? TelegramLogin.find_by(token: token).code : code}" if verb == 'ok' && code
    press_data(data, from: from)
  end

  def press_data(data, from: tg_user)
    bot_update('callback_query' => { 'id' => 'cb1', 'from' => from, 'data' => data,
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
    code = json_response['code']
    expect(code).to match(/\A[1-9]\d\z/)

    poll
    expect(json_response['status']).to eq('pending')

    bot_update('message' => { 'chat' => { 'id' => 777_001, 'type' => 'private' }, 'from' => tg_user, 'text' => "/start login_#{token}" })
    expect(sent.last[0]).to eq('sendMessage')
    codes, reject = sent.last[1][:reply_markup][:inline_keyboard]
    expect(codes.map { |b| b[:text] }).to include(code)
    expect(codes.map { |b| b[:text] }.uniq.size).to eq(3)
    expect(codes.map { |b| b[:callback_data] }).to all(start_with("ok:#{token}:"))
    expect(reject.map { |b| b[:callback_data] }).to eq([ "no:#{token}" ])

    expect { press('ok') }.to change(User, :count).by(1)
    user = User.find_by(telegram_id: 777_001)
    expect(user.name).to eq('Айгерим Б')
    expect(user.categories).not_to be_empty

    poll
    expect(json_response['status']).to eq('confirmed')
    expect(json_response['user']).not_to have_key('email')
    expect(json_response['user']['telegram_username']).to eq('aigerim')
    get '/api/v1/user', headers: { 'Authorization' => "Bearer #{json_response['token']}" }
    expect(response).to have_http_status(:ok)

    poll
    expect(response).to have_http_status(:gone)
  end

  describe "what someone new starts with" do
    def sign_up(locale: nil, language_code: nil)
      post '/api/v1/auth/telegram', params: { token: token, secret: secret, locale: locale }.compact.to_json,
                                    headers: { 'CONTENT_TYPE' => 'application/json' }
      press('ok', from: tg_user.merge('language_code' => language_code).compact)
      User.find_by!(telegram_id: tg_user['id'])
    end

    it "is named in the language of the sign-in page, whatever Telegram's is" do
      user = sign_up(locale: 'kk', language_code: 'ru')

      expect(user.accounts.pluck(:name)).to contain_exactly('Қолма-қол', 'Kaspi Gold', 'Жинақ')
      expect(user.categories.expenses.pluck(:name)).to include('Азық-түлік', 'Тамақ жеткізу')
      expect(user.categories.incomes.pluck(:name)).to include('Жалақы')
    end

    it "is named in Telegram's language when the client does not say its own" do
      user = sign_up(language_code: 'en')

      expect(user.accounts.pluck(:name)).to include('Cash', 'Savings')
      expect(user.categories.expenses.pluck(:name)).to include('Groceries')
    end

    it "is Russian for a language the site does not speak" do
      user = sign_up(locale: 'de', language_code: 'uz')

      expect(user.accounts.pluck(:name)).to include('Наличные')
      expect(user.categories.expenses.pluck(:name)).to include('Продукты')
    end

    it "leaves what someone already has alone" do
      user = User.from_telegram!(tg_user)

      expect { sign_up(locale: 'en') }.not_to(change { [ user.accounts.order(:id).pluck(:name), user.categories.order(:id).pluck(:name) ] })
    end
  end

  describe 'number matching' do
    it 'cancels the sign-in when another code is pressed' do
      start_login
      wrong = ((10..99).map(&:to_s) - [ json_response['code'] ]).first
      press('ok', code: wrong)

      expect(sent.last[1][:text]).to include('Код не совпал')
      poll
      expect(json_response['status']).to eq('rejected')
      expect(User.where(telegram_id: 777_001)).to be_empty
    end

    it 'refuses a confirmation without a code (an old button)' do
      start_login
      press('ok', code: nil)
      poll
      expect(json_response['status']).to eq('rejected')
    end

    it 'gives every sign-in its own code' do
      codes = Array.new(30) { TelegramLogin.new(token: SecureRandom.alphanumeric(32)).code }
      expect(codes.uniq.size).to be > 1
      expect(codes).to all(match(/\A[1-9]\d\z/))
    end
  end

  describe 'after a sign-in' do
    it 'offers to end every session, which ends the new one too' do
      start_login
      press('ok')
      expect(sent.last[1][:reply_markup][:inline_keyboard].flatten.map { |b| b[:callback_data] }).to eq([ 'revoke' ])
      poll
      headers = { 'Authorization' => "Bearer #{json_response['token']}" }

      press_data('revoke')
      expect(sent.last[1][:text]).to include('Все сессии завершены')
      expect(sent.last[1]).not_to have_key(:reply_markup)

      get '/api/v1/user', headers: headers
      expect(response).to have_http_status(:unauthorized)
    end

    it "touches nobody's sessions for a Telegram account without one" do
      someone = create(:user)
      expect { press_data('revoke', from: { 'id' => 1 }) }.not_to change { someone.reload.session_token }
      expect(sent.last[1][:text]).to eq('Аккаунт не найден.')
    end
  end

  it 'does not hand out a confirmed sign-in nobody collected within its ten minutes' do
    start_login
    press('ok')
    travel 11.minutes do
      poll
      expect(response).to have_http_status(:gone)
      expect(json_response).not_to have_key('token')
    end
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
    code = TelegramLogin.find_by(token: token).code
    post '/telegram/webhook', params: { 'callback_query' => { 'data' => "ok:#{token}:#{code}", 'from' => tg_user } }.to_json,
                              headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unauthorized)
    expect(TelegramLogin.find_by(token: token).status).to eq('pending')
  end

  it 'rejects malformed tokens and short secrets' do
    post '/api/v1/auth/telegram', params: { token: 'short', secret: secret }.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unprocessable_content)
    post '/api/v1/auth/telegram', params: { token: token, secret: 'short' }.to_json, headers: { 'CONTENT_TYPE' => 'application/json' }
    expect(response).to have_http_status(:unprocessable_content)
  end
end
