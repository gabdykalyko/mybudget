# frozen_string_literal: true

# The two files that let a link to the site open the installed app instead of
# the browser: Apple's app site association and Android's asset links. Both
# come from the environment, because the team id and the signing certificate
# exist only once the store accounts do; without them the files 404 and links
# simply open the site. The same shape as duel's and dentistry's.
#
# Claimed: the site's pages after sign-in, in each language (/transactions,
# /kk/goals/3/edit), and the old web build's /app/... (links already sent),
# which the app opens at its own screens (mobile/lib/links.ts). Not the
# landing, the policy or the sign-in page: the app has no screen for the first
# two, and a sign-in on the site must finish in the browser that began it.
class AppLinksController < ActionController::Base # rubocop:disable Rails/ApplicationController
  BUNDLE_ID = "kz.budget.app" # mobile/app.json, ios.bundleIdentifier and android.package
  # The site's sections with a screen in the app (config/routes.rb).
  SECTIONS = %w[dashboard transactions transfers accounts categories analytics budgets goals recurring settings more].freeze
  # Android's pathPrefix entries in mobile/app.json, the same list.
  PREFIXES = ([ "/app" ] + [ "", "/kk", "/en" ].flat_map { |locale| SECTIONS.map { |s| "#{locale}/#{s}" } }).freeze
  PATHS = PREFIXES.flat_map { |prefix| [ prefix, "#{prefix}/*" ] }.freeze

  def apple
    team_id = ENV["APPLE_TEAM_ID"].presence
    return head :not_found unless team_id

    render json: {
      applinks: {
        details: [ { appIDs: [ "#{team_id}.#{BUNDLE_ID}" ], components: PATHS.map { |path| { "/": path } } } ]
      }
    }
  end

  def android
    fingerprints = ENV.fetch("ANDROID_CERT_SHA256", "").split(",").map(&:strip).compact_blank
    return head :not_found if fingerprints.empty?

    render json: [ {
      relation: [ "delegate_permission/common.handle_all_urls" ],
      target: { namespace: "android_app", package_name: BUNDLE_ID, sha256_cert_fingerprints: fingerprints }
    } ]
  end
end
