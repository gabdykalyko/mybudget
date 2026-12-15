# frozen_string_literal: true

require "rails_helper"

# The site's home page after sign-in (DashboardsController): the same numbers
# the API's /analytics/dashboard gives the app (Overview), and only the
# signed-in person's.
RSpec.describe "Site dashboard", type: :request do
  let(:user) { create(:user, name: "Айгерим") }
  let(:card) { create(:account, user: user, name: "Kaspi Gold", balance: 0) }
  let(:food) { create(:category, user: user, name: "Продукты", category_type: :expense) }
  let(:salary) { create(:category, user: user, name: "Зарплата", category_type: :income) }

  before do
    create(:transaction, user: user, account: card, category: salary, transaction_type: :income, amount: 500_000, description: "Аванс")
    create(:transaction, user: user, account: card, category: food, amount: 12_345, description: "Magnum")
    sign_in user, scope: :api_v1_user
  end

  it "shows the balance, this month and the last operations, as in the app" do
    get "/dashboard"

    expect(response).to have_http_status(:ok)
    body = response.body
    expect(body).to include("487 655 ₸")   # balance across accounts
    expect(body).to include("+500 000 ₸")  # this month's income
    expect(body).to include("−12 345 ₸") # this month's expense
    expect(body).to include("Magnum", "Продукты", "Kaspi Gold")
    expect(response.headers["X-Robots-Tag"]).to eq "noindex, nofollow"
  end

  it "counts the same as the API's dashboard" do
    get "/api/v1/analytics/dashboard"
    api = response.parsed_body

    get "/dashboard"
    expect(api.dig("balance", "balance")).to eq 487_655.0
    expect(api.dig("this_month", "income")).to eq 500_000.0
    expect(api["recent_transactions"].map { |t| t["description"] }).to eq %w[Magnum Аванс]
  end

  it "shows nobody else's money" do
    stranger = create(:user)
    stranger_account = create(:account, user: stranger, name: "Чужой счёт", balance: 999_999)
    create(:transaction, user: stranger, account: stranger_account, category: create(:category, user: stranger), amount: 777, description: "Чужая покупка")

    get "/dashboard"

    expect(response.body).not_to include("Чужая покупка", "Чужой счёт", "999 999")
  end

  it "speaks Kazakh under /kk, with its own links" do
    get "/kk/dashboard"

    expect(response.body).to include('<html lang="kk">', "Басты бет", "Соңғы операциялар")
    expect(response.body).to include('href="/kk/more"')
  end

  it "says so when there are no operations yet" do
    Transaction.where(user: user).delete_all
    get "/dashboard"

    expect(response.body).to include("Пока нет операций")
  end
end
