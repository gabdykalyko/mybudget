# frozen_string_literal: true

require "rails_helper"

# The site's pages say what they may load and run; the import map's inline
# scripts carry the nonce the header names, and nothing else inline may run.
RSpec.describe "Content-Security-Policy", type: :request do
  def policy
    response.headers["Content-Security-Policy"].to_s
  end

  it "is sent with a signed-in page, and its inline scripts carry the nonce" do
    sign_in_on_site(create(:user))
    get "/dashboard"

    expect(policy).to include("default-src 'self'", "object-src 'none'", "frame-ancestors 'none'", "form-action 'self'")
    nonce = policy[/script-src 'self' 'nonce-([^']+)'/, 1]
    expect(nonce).to be_present
    expect(policy).not_to match(/script-src[^;]*unsafe-inline/)

    inline_scripts = response.body.scan(/<script(?![^>]*\ssrc=)[^>]*>/)
    expect(inline_scripts).not_to be_empty
    expect(inline_scripts).to all(include(%(nonce="#{nonce}")))
    expect(response.body).to include(%(<meta name="csp-nonce" content="#{nonce}"))
  end

  it "is sent with the sign-in page and the public pages" do
    get "/login"
    expect(policy).to include("script-src 'self'")

    get "/"
    expect(policy).to include("default-src 'self'")
  end

  # Building the header must not start a session: the phone and the public
  # pages get no cookie.
  it "starts no session on its own" do
    get "/"
    expect(response.headers["Set-Cookie"].to_s).not_to include("_budget_session")

    get "/api/v1/auth/telegram/status"
    expect(response.headers["Set-Cookie"].to_s).not_to include("_budget_session")
  end
end
