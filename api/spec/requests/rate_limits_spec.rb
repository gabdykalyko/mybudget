# frozen_string_literal: true

require "rails_helper"

# The test cache counts nothing (null_store), so these make it answer a count
# over the limit and check what each kind of request is told.
RSpec.describe "Rate limits", type: :request do
  def over_the_limit(by: 1_000)
    allow(Rails.cache).to receive(:increment).and_return(by)
  end

  it "answers the API with 429 before looking at the token" do
    over_the_limit
    get "/api/v1/accounts", headers: auth_headers(create(:user))

    expect(response).to have_http_status(:too_many_requests)
    expect(json_response).to eq("error" => "Too many requests")
  end

  it "counts every API call of an address together, under one key" do
    keys = []
    allow(Rails.cache).to receive(:increment) { |key, *| keys << key; 1 }
    headers = auth_headers(create(:user))
    get "/api/v1/accounts", headers: headers
    get "/api/v1/categories", headers: headers

    expect(keys.uniq).to eq([ "rate-limit:api:127.0.0.1" ])
  end

  it "keeps the sign-in's polls and starts on separate counters" do
    keys = []
    allow(Rails.cache).to receive(:increment) { |key, *| keys << key; 1 }
    get "/api/v1/auth/telegram/#{'a' * 32}", headers: { "X-Login-Secret" => "x" }
    post "/api/v1/auth/telegram", params: { token: "a" * 32, secret: "s" * 43 }

    expect(keys).to eq([ "rate-limit:api/v1/auth/telegram:poll:127.0.0.1", "rate-limit:api/v1/auth/telegram:start:127.0.0.1" ])
  end

  it "answers the site with 429 and a sentence in the page's language" do
    over_the_limit
    get "/kk/login"

    expect(response).to have_http_status(:too_many_requests)
    expect(response.body).to include("Сұраныс тым көп")
  end

  it "limits sign-out" do
    over_the_limit
    delete "/api/v1/auth/sign_out", headers: { "Authorization" => "Bearer x" }

    expect(response).to have_http_status(:too_many_requests)
  end
end
