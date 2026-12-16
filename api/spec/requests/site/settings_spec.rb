# frozen_string_literal: true

require "rails_helper"

# Settings on the site: the name, the language links, and deleting the
# account with everything in it.
RSpec.describe "Site settings", type: :request do
  let(:user) { User.from_telegram!("id" => 4242, "username" => "aigerim", "first_name" => "Айгерим") }

  before { sign_in_on_site(user) }

  it "shows the Telegram account, the languages and the currency" do
    get "/kk/settings"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("@aigerim", "₸ KZT", "Аккаунтты жою")
    expect(response.body).to match(%r{href="[^"]*/settings" hreflang="ru"}).and match(%r{href="[^"]*/en/settings" hreflang="en"})
  end

  it "changes the name, and refuses an empty one in the form" do
    patch "/settings", params: { user: { name: "  Айгерим Б.  " } }
    expect(response).to redirect_to("/settings")
    expect(user.reload.name).to eq "Айгерим Б."

    patch "/settings", params: { user: { name: "" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.name).to eq "Айгерим Б."
  end

  it "deletes the account and everything in it, and ends the session" do
    create(:transaction, user: user, category: user.categories.first, amount: 100)
    other = create(:user)

    delete "/settings/account"

    expect(response).to redirect_to("/login")
    expect(User.exists?(user.id)).to be false
    expect(Transaction.where(user_id: user.id)).to be_empty
    expect(Account.where(user_id: user.id)).to be_empty
    expect(User.exists?(other.id)).to be true

    get "/dashboard"
    expect(response).to redirect_to("/login?return_to=%2Fdashboard")
  end

  it "signs out everywhere: this browser, a copy of its cookie and the app" do
    copy = cookies["_budget_session"]
    phone = auth_headers(user)

    get "/settings"
    expect(response.body).to include("Выйти на всех устройствах")

    delete "/settings/sessions"
    expect(response).to redirect_to("/login")
    follow_redirect!
    expect(response.body).to include("Вы вышли на всех устройствах")

    get "/dashboard"
    expect(response).to redirect_to("/login?return_to=%2Fdashboard")

    cookies["_budget_session"] = copy
    get "/dashboard"
    expect(response).to redirect_to("/login?return_to=%2Fdashboard")

    get "/api/v1/user", headers: phone
    expect(response).to have_http_status(:unauthorized)
  end

  it "asks to sign in before anything" do
    delete "/logout"

    delete "/settings/account"
    expect(response).to redirect_to("/login")
    expect(User.exists?(user.id)).to be true
  end
end
