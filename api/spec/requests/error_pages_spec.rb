# frozen_string_literal: true

require "rails_helper"

# What production sends for an unknown address or a failure: public/404.html
# and public/500.html, in all three languages, each with a way back.
RSpec.describe "Error pages" do
  around do |example|
    env = Rails.application.env_config
    before = env.slice("action_dispatch.show_exceptions", "action_dispatch.show_detailed_exceptions")
    env["action_dispatch.show_exceptions"] = :all
    env["action_dispatch.show_detailed_exceptions"] = false
    example.run
  ensure
    env.merge!(before)
  end

  def links = Nokogiri::HTML5(response.body).css("section a").map { |a| a["href"] }

  it "answers an unknown address with a page that leads home" do
    get "/no-such-page", headers: { "Accept" => "text/html" }

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Такой страницы нет", "Мұндай бет жоқ", "This page does not exist")
    expect(links).to eq %w[/ /kk /en]
  end

  it "answers a failure with a page that leads home" do
    allow_any_instance_of(PagesController).to receive(:home).and_raise("boom")

    get "/", headers: { "Accept" => "text/html" }

    expect(response).to have_http_status(:internal_server_error)
    expect(response.body).to include("Что-то сломалось")
    expect(links).to eq %w[/ /kk /en]
  end

  it "keeps answering the API in JSON" do
    get "/api/v1/no-such-thing", headers: { "Accept" => "application/json" }

    expect(response).to have_http_status(:not_found)
    expect(response.parsed_body).to include("status" => 404)
  end
end
