# frozen_string_literal: true

require "rails_helper"

# Accounts on the site (AccountsController) and moving money between them
# (TransfersController): only the signed-in person's accounts.
RSpec.describe "Site accounts and transfers", type: :request do
  let(:user) { create(:user) }
  let!(:card) { create(:account, user: user, name: "Kaspi Gold", balance: 50_000, account_type: :card) }
  let!(:savings) { create(:account, user: user, name: "Накопления", balance: 10_000, account_type: :savings) }
  let(:stranger_account) { create(:account, user: create(:user), name: "Чужой счёт", balance: 999_999) }

  before { sign_in_on_site(user) }

  def money(text) = "#{text.tr(" ", " ")} ₸"

  describe "GET /accounts" do
    it "shows the total, each account and the transfer, and nobody else's" do
      stranger_account

      get "/accounts"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(money("60 000"), "Kaspi Gold", "Накопления", money("50 000"), "2 счёта", 'href="/transfers/new"')
      expect(response.body).not_to include("Чужой счёт", "999")
    end

    it "speaks Kazakh under /kk" do
      get "/kk/accounts"

      expect(response.body).to include('<html lang="kk">', "Шоттар", "Жалпы баланс")
    end
  end

  describe "creating, changing and deleting" do
    it "adds an account with a starting balance typed with spaces" do
      post "/accounts", params: { account: { name: " Халык ", account_type: "cash", balance: "1 500", color: "#22c55e" } }

      expect(response).to redirect_to("/accounts")
      expect(user.accounts.find_by(name: "Халык")).to have_attributes(account_type: "cash", balance: 1_500, color: "#22c55e", currency: "KZT")
    end

    it "counts an empty balance as 0 and refuses a missing name in the form" do
      post "/accounts", params: { account: { name: "", account_type: "card", balance: "", color: "#22c55e" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Заполните это поле")
      expect(user.accounts.count).to eq 2
    end

    it "does not take a type or a colour the model does not know" do
      post "/accounts", params: { account: { name: "X", account_type: "crypto", balance: "0", color: "red" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Выберите цвет")
    end

    it "changes an account" do
      patch "/accounts/#{card.id}", params: { account: { name: "Kaspi Red", account_type: "card", balance: "42000", color: "#ef4444" } }

      expect(response).to redirect_to("/accounts")
      expect(card.reload).to have_attributes(name: "Kaspi Red", balance: 42_000, color: "#ef4444")
    end

    it "deletes an account; its operations stay, without an account" do
      operation = create(:transaction, user: user, account: card, category: create(:category, user: user), amount: 100)

      delete "/accounts/#{card.id}"

      expect(response).to redirect_to("/accounts")
      expect(Account.exists?(card.id)).to be false
      expect(operation.reload.account_id).to be_nil
    end

    it "does not find someone else's account" do
      get "/accounts/#{stranger_account.id}/edit"
      expect(response).to have_http_status(:not_found)

      patch "/accounts/#{stranger_account.id}", params: { account: { name: "Моё" } }
      expect(response).to have_http_status(:not_found)

      delete "/accounts/#{stranger_account.id}"
      expect(response).to have_http_status(:not_found)
      expect(stranger_account.reload.name).to eq "Чужой счёт"
    end
  end

  describe "transfers" do
    it "moves money between two of one's accounts" do
      get "/transfers/new"
      expect(response.body).to include("Перевод между счетами", "Kaspi Gold")

      post "/transfers", params: { transfer: { from_account_id: card.id, to_account_id: savings.id, amount: "20 000", transfer_date: "2026-12-10", description: "" } }

      expect(response).to redirect_to("/accounts")
      expect(card.reload.balance).to eq 30_000
      expect(savings.reload.balance).to eq 30_000
      follow_redirect!
      expect(response.body).to include("Перевод выполнен")
    end

    it "says in the form what is wrong: the same account, more than there is" do
      post "/transfers", params: { transfer: { from_account_id: card.id, to_account_id: card.id, amount: "60000", transfer_date: "2026-12-10" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Счета должны быть разными", "На счёте недостаточно средств")
      expect(card.reload.balance).to eq 50_000
    end

    it "moves nothing to or from someone else's account, and tells nothing about it" do
      expect do
        post "/transfers", params: { transfer: { from_account_id: stranger_account.id, to_account_id: savings.id, amount: "1000000", transfer_date: "2026-12-10" } }
        post "/transfers", params: { transfer: { from_account_id: card.id, to_account_id: stranger_account.id, amount: "100", transfer_date: "2026-12-10" } }
      end.not_to(change { [ stranger_account.reload.balance, card.reload.balance, savings.reload.balance ] })

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).not_to include("Чужой счёт")
      expect(Transfer.count).to eq 0
    end
  end
end
