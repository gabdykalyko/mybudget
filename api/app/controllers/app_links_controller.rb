# frozen_string_literal: true

# The two files that let a link to the site open the installed app instead of
# the browser: Apple's app site association and Android's asset links. Both
# come from the environment, because the team id and the signing certificate
# exist only once the store accounts do; without them the files 404 and links
# simply open the web build. The same shape as duel's and dentistry's.
#
# Claimed: the app's own screens (/app/...), which the app opens at its own
# paths (mobile/app/+native-intent.tsx). Not the landing or the policy: the
# app has no screen for them, so they stay in the browser.
class AppLinksController < ActionController::Base # rubocop:disable Rails/ApplicationController
  BUNDLE_ID = "kz.budget.app" # mobile/app.json, ios.bundleIdentifier and android.package
  PATHS = %w[/app /app/*].freeze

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
