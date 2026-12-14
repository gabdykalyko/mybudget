# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::User', type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }

  it 'renames the user' do
    patch '/api/v1/user', params: { user: { name: 'Новое имя' } }, headers: headers
    expect(response).to have_http_status(:ok)
    expect(user.reload.name).to eq('Новое имя')
  end

  describe 'DELETE /api/v1/user' do
    let(:other) { create(:user) }

    before do
      Category.create_defaults_for_user(user)
      Account.create_defaults_for_user(user)
      expense = user.categories.find_by(category_type: :expense)
      user.categories.create!(name: 'Подкатегория', category_type: :expense, color: '#123456', icon: 'tag', parent: expense)
      account, second = user.accounts.first(2)
      create(:transaction, user: user, category: expense, account: account, amount: 100)
      create(:budget, user: user, category: expense)
      create(:goal, user: user)
      create(:recurring_transaction, user: user, category: expense, account: account)
      account.update!(balance: 1_000)
      Transfer.create!(user: user, from_account: account, to_account: second, amount: 10, currency: 'KZT', transfer_date: Date.current)
      TelegramLogin.start!(token: SecureRandom.alphanumeric(32), secret: SecureRandom.alphanumeric(43)).update!(user: user)

      Category.create_defaults_for_user(other)
      create(:transaction, user: other, category: other.categories.find_by(category_type: :expense), amount: 5)
    end

    it 'deletes the account and everything in it, and nobody else' do
      delete '/api/v1/user', headers: headers
      expect(response).to have_http_status(:no_content)

      expect(User.exists?(user.id)).to be(false)
      [ Transaction, Transfer, RecurringTransaction, Budget, Goal, Account, Category ].each do |model|
        expect(model.where(user_id: user.id)).to be_empty, "#{model} left behind"
      end
      expect(TelegramLogin.where(user_id: user.id)).to be_empty

      expect(other.transactions.count).to eq(1)
      expect(other.categories).not_to be_empty
    end

    it 'leaves the old session useless' do
      delete '/api/v1/user', headers: headers
      get '/api/v1/user', headers: headers
      expect(response).to have_http_status(:unauthorized)
    end
  end
end
