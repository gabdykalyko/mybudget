# frozen_string_literal: true

require "rails_helper"

# Rails logs every request's parameters at info, and production logs info:
# money and Telegram data must come out as [FILTERED] (CLAUDE.md, "Rules").
RSpec.describe "Logged parameters" do
  let(:filter) { ActiveSupport::ParameterFilter.new(Rails.application.config.filter_parameters) }

  it "hides an operation's amount and description, keeping the ids" do
    logged = filter.filter(
      "controller" => "api/v1/transactions", "action" => "update", "id" => "7",
      "transaction" => { "amount" => 12_500, "description" => "Аптека", "category_id" => 3 }
    )

    expect(logged).to include("controller" => "api/v1/transactions", "action" => "update", "id" => "7")
    expect(logged["transaction"]).to eq("[FILTERED]")
  end

  it "hides a Telegram update whole" do
    logged = filter.filter(
      "update_id" => 1,
      "message" => { "from" => { "id" => 42, "first_name" => "Айгерим", "username" => "aigerim" }, "text" => "/start" },
      "callback_query" => { "from" => { "id" => 42 }, "data" => "ok:x" }
    )

    expect(logged.values).to all(eq("[FILTERED]"))
  end

  it "hides top-level money fields and unknown keys, numbers included" do
    logged = filter.filter("amount" => 500, "balance" => "1000", "name" => "Карта", "page" => "2", "months" => "6")

    expect(logged).to eq("amount" => "[FILTERED]", "balance" => "[FILTERED]", "name" => "[FILTERED]", "page" => "2", "months" => "6")
  end

  it "keeps the sign-in's token and secret hidden" do
    expect(filter.filter("token" => "t" * 32, "secret" => "s" * 43).values).to all(eq("[FILTERED]"))
  end
end
