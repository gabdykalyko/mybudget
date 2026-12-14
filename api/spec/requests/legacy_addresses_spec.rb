# frozen_string_literal: true

require "rails_helper"

# The old React client (web/, removed in December 2026) lived at these
# addresses. People kept them as bookmarks and on their home screens, so each
# one opens the same screen in the app under /app.
RSpec.describe "The old web client's addresses", type: :request do
  {
    "/login" => "/app/login",
    "/register" => "/app/login",
    "/transactions" => "/app/transactions",
    "/transactions/new" => "/app/transaction/new",
    "/accounts" => "/app/accounts",
    "/categories" => "/app/categories",
    "/analytics" => "/app/analytics",
    "/settings" => "/app/settings"
  }.each do |old, screen|
    it "sends #{old} to #{screen} for good" do
      get old, headers: { "Accept" => "text/html" }

      expect(response).to have_http_status(:moved_permanently)
      expect(response.location).to eq "http://www.example.com#{screen}"
    end
  end

  it "keeps the query string, so a new income stays an income" do
    get "/transactions/new?type=income"

    expect(response.location).to eq "http://www.example.com/app/transaction/new?type=income"
  end

  it "leaves the public pages and the API alone" do
    get "/privacy", headers: { "Accept" => "text/html" }
    expect(response).to have_http_status(:ok)

    get "/api/v1/auth/telegram/status"
    expect(response).to have_http_status(:ok)
  end

  it "has nothing at an address the old client never had" do
    get "/budgets", headers: { "Accept" => "text/html" }

    expect(response).to have_http_status(:not_found)
  end
end
