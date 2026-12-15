# frozen_string_literal: true

require "rails_helper"

# The old React client (web/, removed in December 2026) lived at these
# addresses. People kept them as bookmarks and on their home screens, so each
# one opens the same screen: the site's page where it has one (ADR 0002), the
# app's web build under /app until then.
RSpec.describe "The old web client's addresses", type: :request do
  it "signs in on the site at /login, and /register is the same page" do
    get "/login"
    expect(response).to have_http_status(:ok)

    get "/register"
    expect(response).to have_http_status(:moved_permanently)
    expect(response.location).to eq "http://www.example.com/login"
  end

  it "opens the site's own pages for operations, accounts and categories (sign-in first)" do
    %w[/transactions /transactions/new /accounts /categories].each do |path|
      get path, headers: { "Accept" => "text/html" }

      expect(response).to redirect_to("/login?return_to=#{CGI.escape(path)}")
    end
  end

  it "keeps the query string, so a new income stays an income" do
    get "/transactions/new?type=income", headers: { "Accept" => "text/html" }

    expect(response).to redirect_to("/login?return_to=#{CGI.escape("/transactions/new?type=income")}")
  end

  {
    "/analytics" => "/app/analytics",
    "/settings" => "/app/settings"
  }.each do |old, screen|
    it "sends #{old} to #{screen} for good" do
      get old, headers: { "Accept" => "text/html" }

      expect(response).to have_http_status(:moved_permanently)
      expect(response.location).to eq "http://www.example.com#{screen}"
    end
  end

  it "keeps the query string on the way to the app" do
    get "/analytics?x=1"

    expect(response.location).to eq "http://www.example.com/app/analytics?x=1"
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
