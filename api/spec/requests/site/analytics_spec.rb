# frozen_string_literal: true

require "rails_helper"

# Analytics on the site (AnalyticsController): Report's numbers, the same the
# API gives the app, and only the signed-in person's.
RSpec.describe "Site analytics", type: :request do
  let(:user) { create(:user) }
  let(:card) { create(:account, user: user, name: "Kaspi Gold", balance: 0) }
  let(:cash) { create(:account, user: user, name: "Наличные", balance: 0) }
  let(:food) { create(:category, user: user, name: "Продукты", color: "#f97316", icon: "shopping-cart") }
  let(:coffee) { create(:category, user: user, name: "Кофейни", parent: food, color: "#8b5cf6") }
  let(:salary) { create(:category, user: user, name: "Зарплата", category_type: :income) }

  def money(text) = "#{text.tr(" ", " ")} ₸"

  def operation(**attrs)
    create(:transaction, { user: user, account: card, category: food, description: nil }.merge(attrs))
  end

  around { |example| travel_to(Date.new(2026, 12, 15)) { example.run } }

  before do
    operation(amount: 40_000, transaction_date: Date.new(2026, 12, 3), cashback_amount: 400)
    operation(amount: 10_000, category: coffee, transaction_date: Date.new(2026, 12, 5), account: cash)
    operation(amount: 500_000, category: salary, transaction_type: :income, transaction_date: Date.new(2026, 12, 5))
    operation(amount: 99_000, transaction_date: Date.new(2026, 11, 20))
    stranger = create(:user)
    create(:transaction, user: stranger, category: create(:category, user: stranger, name: "Чужая категория"), amount: 777_777)
    sign_in_on_site(user)
  end

  it "shows this month by default: totals, savings rate, categories with subcategories, six months" do
    get "/analytics"

    expect(response).to have_http_status(:ok)
    body = response.body
    expect(body).to include(money("500 000"), money("50 000"), money("+450 400"), "90,1%") # income, expense, savings, rate
    expect(body).to include("Кэшбэк: #{money("+400")}")
    expect(body).to include("Продукты", "Кофейни", "100%") # the subcategory counts towards its parent
    expect(body).to include("<svg", 'role="img"', "Декабрь 2026", "Июль 2026")
    expect(body).not_to include("Чужая категория", "777")
  end

  it "counts as the API does" do
    get "/api/v1/analytics/summary", params: { start_date: "2026-12-01", end_date: "2026-12-31" }
    api = response.parsed_body

    expect(api).to include("income" => 500_000.0, "expense" => 50_000.0, "cashback" => 400.0, "balance" => 450_400.0)
  end

  it "narrows to a period, a type and an account" do
    get "/analytics", params: { period: "lastMonth" }
    expect(response.body).to include(money("99 000"))

    get "/analytics", params: { type: "income" }
    expect(response.body).to include("Зарплата")

    get "/kk/analytics", params: { account_id: cash.id }
    expect(response.body).to include('<html lang="kk">', "Кофейни", money("10 000"))
    expect(response.body).not_to include(money("40 000"))
  end

  it "shows monthly budgets against this month's spending" do
    create(:budget, user: user, category: food, amount: 30_000, start_date: Date.new(2026, 9, 1))

    get "/analytics"

    expect(response.body).to include("Бюджет vs Факт", money("40 000"), "1 превышено", "Превышено на #{money("10 000")}")
  end
end
