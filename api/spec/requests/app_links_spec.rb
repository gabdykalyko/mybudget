# frozen_string_literal: true

require "rails_helper"

# Links to the site's pages after sign-in, and to the old web build's
# /app/..., open the installed app once the store accounts exist
# (AppLinksController); until then the files are missing and links open the
# site.
RSpec.describe "Universal links", type: :request do
  it "answers 404 until the store accounts exist" do
    get "/.well-known/apple-app-site-association"
    expect(response).to have_http_status(:not_found)
    get "/.well-known/assetlinks.json"
    expect(response).to have_http_status(:not_found)
  end

  it "claims the site's pages after sign-in and the old /app for the iOS app, as JSON" do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("APPLE_TEAM_ID").and_return("ABCDE12345")

    get "/.well-known/apple-app-site-association"

    expect(response.media_type).to eq "application/json"
    detail = JSON.parse(response.body).dig("applinks", "details", 0)
    expect(detail["appIDs"]).to eq [ "ABCDE12345.kz.budget.app" ]
    paths = detail["components"].map { |c| c["/"] }
    expect(paths).to include("/app", "/app/*", "/transactions", "/transactions/*", "/kk/goals", "/kk/goals/*",
                             "/en/dashboard", "/recurring/*", "/transfers/*", "/more")
  end

  it "leaves the landing, the policy and the sign-in page in the browser" do
    paths = AppLinksController::PATHS
    expect(paths).not_to include("/", "/*", "/kk", "/kk/*", "/en/*", "/privacy", "/login", "/kk/login", "/register")
    expect(paths.grep(/privacy|login|register|well-known|api/)).to be_empty
  end

  it "claims on Android the same prefixes as on iOS (mobile/app.json)" do
    filters = JSON.parse(Rails.root.join("../mobile/app.json").read).dig("expo", "android", "intentFilters")
    data = filters.flat_map { |f| f["data"] }
    expect(data.map { |d| d["host"] }.uniq).to eq [ "budget.hokage.dev" ]
    expect(data.map { |d| d["pathPrefix"] }).to match_array AppLinksController::PREFIXES
  end

  it "claims only sections the site has" do
    AppLinksController::SECTIONS.each do |section|
      path = section == "transfers" ? "/transfers/new" : "/#{section}" # a transfer has only its form
      expect { Rails.application.routes.recognize_path(path) }.not_to raise_error
    end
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
