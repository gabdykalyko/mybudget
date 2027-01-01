# frozen_string_literal: true

require "rails_helper"

# The public pages Rails renders: the landing and the privacy policy. Russian
# at the bare path, Kazakh under /kk, English under /en; the action opens the
# site after sign-in in the same language. docs/decisions.md, "Public pages on Rails".
RSpec.describe "Public pages", type: :request do
  def page(path, headers: {})
    get path, headers: { "Accept" => "text/html" }.merge(headers)
  end

  describe "the landing" do
    it "is Russian at / and points at the app" do
      page "/"

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq "text/html"
      expect(response.body).to include('<html lang="ru">', "Куда уходят деньги", 'href="/dashboard"', 'href="/privacy"')
      expect(response.body).to include('hreflang="kk" href="http://www.example.com/kk"',
                                       'hreflang="en" href="http://www.example.com/en"')
    end

    it "is Kazakh under /kk, and its links stay Kazakh" do
      page "/kk"

      expect(response.body).to include('<html lang="kk">', "Ақша қайда кететіні", 'href="/kk/privacy"')
      expect(response.body).to include('href="/kk/dashboard"') # the site after sign-in is in Kazakh too
    end

    it "is English under /en" do
      page "/en"

      expect(response.body).to include('<html lang="en">', "See where your money goes", 'href="/en/dashboard"')
    end

    it "has no other language prefix" do
      page "/de"

      expect(response).to have_http_status(:not_found)
    end

    it "stays out of search unless the owner opens it up" do
      page "/"
      expect(response.headers["X-Robots-Tag"]).to eq "noindex, nofollow"
      expect(response.body).to include('name="robots" content="noindex, nofollow"')

      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("SEO_INDEXING").and_return("on")
      page "/"
      expect(response.headers["X-Robots-Tag"]).to be_nil
      expect(response.body).not_to include('name="robots"')
    end

    it "answers a messenger's preview, which asks for anything" do
      get "/kk", headers: { "Accept" => "*/*" }

      expect(response).to have_http_status(:ok)
      expect(response.body).to include('property="og:title"', 'content="http://www.example.com/og/budget-kk.png"')
    end

    it "links a stylesheet that exists" do
      page "/"
      css = response.body[%r{/assets/tailwind-[^"]+\.css}]

      get css
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("--budget-accent")
    end
  end

  describe "the privacy policy" do
    it "is the binding Russian text at /privacy, with the contact as a link" do
      page "/privacy"

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Политика конфиденциальности", "Hetzner", "Cloudflare R2",
                                       '<a class="text-accent" href="https://t.me/gabdykalyk">@gabdykalyk</a>')
      expect(response.body).not_to include("%{contact}", "translation missing")
    end

    # The app keeps what was read on the phone (mobile/lib/offlineCache.ts).
    it "says what the app keeps on the phone, in every language" do
      { "/privacy" => "Копия на телефоне", "/kk/privacy" => "Телефондағы көшірме", "/en/privacy" => "The copy on your phone" }.each do |path, title|
        page path
        expect(response.body).to include(title)
      end
    end

    it "says the translations are translations" do
      page "/kk/privacy"
      expect(response.body).to include('<html lang="kk">', "Құпиялық саясаты", "Бұл — аударма")

      page "/en/privacy"
      expect(response.body).to include('<html lang="en">', "Privacy policy", "This is a translation")
    end
  end

  it "has an image for every language's link preview" do
    PublicController::LOCALES.each do |locale|
      expect(Rails.public_path.join("og/budget-#{locale}.png")).to exist
    end
  end
end
