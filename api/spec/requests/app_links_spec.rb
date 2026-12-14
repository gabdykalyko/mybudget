# frozen_string_literal: true

require "rails_helper"

# Links to /app/... open the installed app once the store accounts exist
# (AppLinksController); until then the files are missing and links open the
# web build.
RSpec.describe "Universal links", type: :request do
  it "answers 404 until the store accounts exist" do
    get "/.well-known/apple-app-site-association"
    expect(response).to have_http_status(:not_found)
    get "/.well-known/assetlinks.json"
    expect(response).to have_http_status(:not_found)
  end

  it "claims only the app's screens for the iOS app, as JSON" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("APPLE_TEAM_ID").and_return("ABCDE12345")

    get "/.well-known/apple-app-site-association"

    expect(response.media_type).to eq "application/json"
    detail = JSON.parse(response.body).dig("applinks", "details", 0)
    expect(detail["appIDs"]).to eq [ "ABCDE12345.kz.budget.app" ]
    expect(detail["components"].map { |c| c["/"] }).to eq %w[/app /app/*]
  end

  it "names the Android app and its signing certificates" do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("ANDROID_CERT_SHA256", "").and_return("AA:BB, CC:DD")

    get "/.well-known/assetlinks.json"

    target = JSON.parse(response.body).dig(0, "target")
    expect(target).to include("package_name" => "kz.budget.app", "sha256_cert_fingerprints" => %w[AA:BB CC:DD])
  end

  it "names the same app as mobile/app.json" do
    expo = JSON.parse(Rails.root.join("../mobile/app.json").read).fetch("expo")
    expect([ expo.dig("ios", "bundleIdentifier"), expo.dig("android", "package") ]).to all(eq AppLinksController::BUNDLE_ID)
    expect(expo.dig("ios", "associatedDomains")).to eq [ "applinks:budget.hokage.dev" ]
  end
end
