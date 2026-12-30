# frozen_string_literal: true

require "rails_helper"

# Operations on the site (TransactionsController): the app's list, filters
# and form, and only the signed-in person's operations, accounts and
# categories.
RSpec.describe "Site operations", type: :request do
  let(:user) { create(:user) }
  let(:card) { create(:account, user: user, name: "Kaspi Gold", balance: 0) }
  let(:cash) { create(:account, user: user, name: "Наличные", balance: 0) }
  let(:food) { create(:category, user: user, name: "Продукты", category_type: :expense) }
  let(:salary) { create(:category, user: user, name: "Зарплата", category_type: :income) }

  let(:stranger) { create(:user) }
  let(:stranger_account) { create(:account, user: stranger, name: "Чужой счёт", balance: 5_000) }
  let(:stranger_category) { create(:category, user: stranger, name: "Чужая категория") }
  let!(:stranger_transaction) do
    create(:transaction, user: stranger, account: stranger_account, category: stranger_category, amount: 777, description: "Чужая покупка")
  end

  before { sign_in_on_site(user) }

  # "500 000" as the page writes it: non-breaking spaces, then ₸.
  def money(text) = "#{text.tr(" ", "\u00A0")}\u00A0₸"

  def operation(**attrs)
    create(:transaction, { user: user, account: card, category: food, amount: 1_000, description: nil }.merge(attrs))
  end

  describe "GET /transactions" do
    it "lists the person's operations with totals, and nobody else's" do
      operation(amount: 12_345, description: "Magnum")
      operation(category: salary, transaction_type: :income, amount: 500_000, description: "Аванс")

      get "/transactions"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Magnum", "Аванс", "Продукты", "Kaspi Gold")
      expect(response.body).to include(money("+500 000"), money("−12 345"), money("+487 655"))
      expect(response.body).not_to include("Чужая покупка", "Чужой счёт")
    end

    it "filters by type, account and period, as the app does" do
      travel_to Date.new(2026, 12, 15) do
        operation(description: "Сегодня наличными", account: cash)
        operation(description: "Ноябрьская покупка", transaction_date: Date.new(2026, 11, 20))
        operation(description: "Доход", category: salary, transaction_type: :income)

        get "/transactions", params: { type: "expense" }
        expect(response.body).to include("Сегодня наличными", "Ноябрьская покупка")
        expect(response.body).not_to include(">Доход<")

        get "/transactions", params: { account_id: cash.id }
        expect(response.body).to include("Сегодня наличными")
        expect(response.body).not_to include("Ноябрьская покупка")

        get "/transactions", params: { period: "lastMonth" }
        expect(response.body).to include("Ноябрьская покупка")
        expect(response.body).not_to include("Сегодня наличными")

        get "/transactions", params: { period: "custom", from: "2026-11-01", to: "2026-11-30" }
        expect(response.body).to include("Ноябрьская покупка")
        expect(response.body).not_to include("Сегодня наличными")
      end
    end

    it "shows nothing for someone else's account, and ignores what it does not know" do
      operation(description: "Моя")

      get "/transactions", params: { account_id: stranger_account.id }
      expect(response.body).not_to include("Моя", "Чужая покупка")

      get "/transactions", params: { type: "bogus", period: "forever", from: "2026-13-45" }
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Моя")
    end

    it "goes page by page, keeping the filters" do
      31.times { |i| operation(description: "Покупка #{i}", transaction_date: Date.current - i) }

      get "/transactions", params: { type: "expense" }
      expect(response.body).to include("Покупка 0", "Покупка 29")
      expect(response.body).not_to include("Покупка 30")
      expect(response.body).to include('href="/transactions?page=2&amp;type=expense"')

      get "/transactions", params: { type: "expense", page: 2 }
      expect(response.body).to include("Покупка 30")
      expect(response.body).not_to include("Покупка 29<")
    end

    it "asks to sign in first" do
      delete "/logout"
      get "/transactions?type=income"

      expect(response).to redirect_to("/login?return_to=#{CGI.escape("/transactions?type=income")}")
    end
  end

  describe "new and create" do
    it "opens an income when asked, dated today in Almaty" do
      travel_to Time.utc(2026, 12, 14, 20, 0) do # 01:00 on the 15th in Almaty
        get "/kk/transactions/new", params: { type: "income" }

        expect(response).to have_http_status(:ok)
        expect(response.body).to include('value="income" checked="checked"', 'value="2026-12-15"', "Жаңа операция")
      end
    end

    it "adds an expense typed with spaces and a comma, and moves the balance" do
      post "/transactions", params: {
        transaction: { transaction_type: "expense", amount: "12 500,50", category_id: food.id, account_id: card.id,
                       transaction_date: "2026-12-10", description: "  Magnum  ", cashback_amount: "125" },
        return_to: "/dashboard"
      }

      expect(response).to redirect_to("/dashboard")
      transaction = user.transactions.last
      expect(transaction).to have_attributes(amount: 12_500.5, description: "Magnum", cashback_amount: 125, currency: "KZT")
      expect(card.reload.balance).to eq(-12_500.5)
      follow_redirect!
      expect(response.body).to include("Операция сохранена")
    end

    it "drops cashback on an income" do
      post "/transactions", params: { transaction: { transaction_type: "income", amount: "100", category_id: salary.id, transaction_date: "2026-12-10", cashback_amount: "5" } }

      expect(user.transactions.last.cashback_amount).to be_nil
    end

    it "shows the model's refusals in the form, in the page's language" do
      post "/kk/transactions", params: { transaction: { transaction_type: "expense", amount: "0", category_id: "", transaction_date: "2026-12-10" } }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("Жаңа операция", 'aria-invalid="true"')
      expect(user.transactions.count).to eq 0
    end

    it "refuses someone else's account or category" do
      expect do
        post "/transactions", params: { transaction: { transaction_type: "expense", amount: "100", category_id: stranger_category.id, account_id: stranger_account.id, transaction_date: "2026-12-10" } }
      end.not_to(change { stranger_account.reload.balance })

      expect(response).to have_http_status(:unprocessable_content)
      expect(user.transactions.count).to eq 0
      expect(response.body).not_to include("Чужая категория", "Чужой счёт")
    end

    it "never sends the person elsewhere after saving" do
      post "/transactions", params: { transaction: { transaction_type: "expense", amount: "100", category_id: food.id, transaction_date: "2026-12-10" }, return_to: "//evil.example/x" }

      expect(response).to redirect_to("/transactions")
    end

    it "does not take a type the model does not know" do
      post "/transactions", params: { transaction: { transaction_type: "gift", amount: "100", category_id: food.id, transaction_date: "2026-12-10" } }

      expect(user.transactions.last).to be_expense
    end
  end

  describe "the account a new operation starts on" do
    def chosen
      get "/transactions/new"
      Nokogiri::HTML5(response.body).at_css("#transaction_account_id option[selected]")&.[]("value")
    end

    it "is the one the latest operation with an account went to" do
      operation(account: cash, created_at: 2.days.ago)
      operation(account: card, created_at: 1.day.ago)
      operation(account: nil)

      expect(chosen).to eq card.id.to_s
    end

    it "is the only account of someone who has one" do
      card

      expect(chosen).to eq card.id.to_s
    end

    it "is cash before there is any operation" do
      card
      wallet = create(:account, :cash, user: user)

      expect(chosen).to eq wallet.id.to_s
    end

    it "is none when nothing tells which" do
      card
      cash

      expect(chosen).to eq ""
    end

    it "keeps \"no account\" as the last choice, and takes it as said" do
      card
      get "/transactions/new"
      expect(Nokogiri::HTML5(response.body).css("#transaction_account_id option").last).to have_attributes(text: "Без счёта")

      post "/transactions", params: { transaction: { transaction_type: "expense", amount: "100", category_id: food.id, account_id: "", transaction_date: "2026-12-10" } }

      expect(user.transactions.sole.account_id).to be_nil
      expect(card.reload.balance).to eq 0
    end

    it "does not give an account to an old operation that has none" do
      old = operation(account: nil)
      card

      get "/transactions/#{old.id}/edit"

      expect(Nokogiri::HTML5(response.body).at_css("#transaction_account_id option[selected]")["value"]).to eq ""
    end
  end

  describe "edit, update and destroy" do
    let!(:transaction) { operation(amount: 1_000, description: "Было") }

    it "changes an operation and its account's balance" do
      get "/transactions/#{transaction.id}/edit"
      expect(response.body).to include("Было", "Редактировать операцию")

      patch "/transactions/#{transaction.id}", params: { transaction: { amount: "2500", description: "Стало", account_id: cash.id } }

      expect(response).to redirect_to("/transactions")
      expect(transaction.reload).to have_attributes(amount: 2_500, description: "Стало", account_id: cash.id)
      expect(card.reload.balance).to eq 0
      expect(cash.reload.balance).to eq(-2_500)
    end

    it "keeps the type of an operation" do
      patch "/transactions/#{transaction.id}", params: { transaction: { transaction_type: "income", amount: "5" } }

      expect(transaction.reload).to be_expense
    end

    it "deletes an operation and gives its amount back" do
      delete "/transactions/#{transaction.id}"

      expect(response).to redirect_to("/transactions")
      expect { transaction.reload }.to raise_error(ActiveRecord::RecordNotFound)
      expect(card.reload.balance).to eq 0
    end

    it "does not find someone else's operation" do
      get "/transactions/#{stranger_transaction.id}/edit"
      expect(response).to have_http_status(:not_found)

      patch "/transactions/#{stranger_transaction.id}", params: { transaction: { amount: "1" } }
      expect(response).to have_http_status(:not_found)

      delete "/transactions/#{stranger_transaction.id}"
      expect(response).to have_http_status(:not_found)
      expect(stranger_transaction.reload.amount).to eq 777
    end
  end
end
