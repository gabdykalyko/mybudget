# frozen_string_literal: true

# The Expo app's web build lived under /app until ADR 0002 (December 2026).
# Its addresses are in bookmarks, on home screens and in messages, so each
# one answers 301 with the site's page for the same screen (config/routes.rb).
#
# - The query string stays (/app/transaction/new?type=income keeps the
#   income), except ?lng=: the web build's language becomes the site's
#   locale prefix (/app/transactions?lng=kk → /kk/transactions).
# - An address the web build never had, its bundles included, goes to the
#   dashboard: after sign-in that is where /app itself opened.
#
# The phone keeps claiming /app/* too (AppLinksController), and opens such a
# link at the app's own screen (mobile/lib/links.ts).
module AppAddresses
  # The web build's screens (mobile/app/) → the site's pages.
  SCREENS = {
    "" => "/dashboard",
    "transactions" => "/transactions",
    "transaction/new" => "/transactions/new",
    "accounts" => "/accounts",
    "categories" => "/categories",
    "analytics" => "/analytics",
    "budgets" => "/budgets",
    "goals" => "/goals",
    "recurring" => "/recurring",
    "settings" => "/settings",
    "login" => "/login"
  }.freeze
  FALLBACK = "/dashboard"
  LOCALES = %w[kk en].freeze

  # rest: what followed /app/ ("transaction/new", nil for /app itself);
  # query: the request's query string.
  def self.site_path(rest, query)
    path = SCREENS.fetch(rest.to_s.delete_suffix("/"), FALLBACK)
    params = query.to_s.split("&").reject(&:empty?)
    lng = params.find { |pair| pair.start_with?("lng=") }
    locale = lng&.delete_prefix("lng=")&.slice(0, 2)
    kept = params - [ lng ]

    prefix = LOCALES.include?(locale) ? "/#{locale}" : ""
    kept.empty? ? "#{prefix}#{path}" : "#{prefix}#{path}?#{kept.join("&")}"
  end
end
