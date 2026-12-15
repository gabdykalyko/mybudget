# frozen_string_literal: true

require "rails_helper"

# The Expo app's web build lived under /app until ADR 0002. Its addresses
# answer 301 with the site's page for the same screen (lib/app_addresses.rb).
RSpec.describe "The web build's /app addresses", type: :request do
  def location_of(path)
    get path, headers: { "Accept" => "text/html" }
    expect(response).to have_http_status(:moved_permanently)
    response.location.delete_prefix("http://www.example.com")
  end

  {
    "/app" => "/dashboard",
    "/app/" => "/dashboard",
    "/app/transactions" => "/transactions",
    "/app/transaction/new" => "/transactions/new",
    "/app/accounts" => "/accounts",
    "/app/categories" => "/categories",
    "/app/analytics" => "/analytics",
    "/app/budgets" => "/budgets",
    "/app/goals" => "/goals",
    "/app/recurring" => "/recurring",
    "/app/settings" => "/settings",
    "/app/login" => "/login"
  }.each do |old, page|
    it "sends #{old} to #{page}" do
      expect(location_of(old)).to eq page
    end
  end

  it "keeps a trailing slash out of the way" do
    expect(location_of("/app/transactions/")).to eq "/transactions"
  end

  it "keeps the query string, so a new income stays an income" do
    expect(location_of("/app/transaction/new?type=income")).to eq "/transactions/new?type=income"
  end

  it "turns the web build's language into the site's locale prefix" do
    expect(location_of("/app?lng=kk")).to eq "/kk/dashboard"
    expect(location_of("/app/transaction/new?type=income&lng=en")).to eq "/en/transactions/new?type=income"
    expect(location_of("/app/settings?lng=ru")).to eq "/settings"
    expect(location_of("/app/settings?lng=de")).to eq "/settings"
  end

  it "sends an address the web build never had, its old bundles too, to the dashboard" do
    expect(location_of("/app/reports")).to eq "/dashboard"
    expect(location_of("/app/_expo/static/js/web/entry-0123abcd.js")).to eq "/dashboard"
  end

  it "does not leave the site, whatever the path says" do
    expect(location_of("/app//evil.example/x")).to eq "/dashboard"
    expect(location_of("/app/settings?next=https://evil.example")).to eq "/settings?next=https://evil.example"
  end

  it "takes only /app itself, not a longer word" do
    get "/apples", headers: { "Accept" => "text/html" }
    expect(response).to have_http_status(:not_found)
  end

  it "lands on the page, sign-in first" do
    get location_of("/app/goals?lng=kk"), headers: { "Accept" => "text/html" }
    expect(response).to redirect_to("/kk/login?return_to=#{CGI.escape("/kk/goals")}")
  end
end
