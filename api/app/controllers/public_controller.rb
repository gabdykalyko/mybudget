# frozen_string_literal: true

# The public pages: what people find by search or open from a link in a
# messenger, without an account and without JavaScript (ADR 0001,
# docs/decisions.md "Public pages on Rails"). Russian at the bare path, Kazakh
# under /kk and English under /en, the app's three languages. The product
# itself is the app: its web build under /app, the installed app on a phone.
#
# Not ApplicationController: that one is the JSON API (ActionController::API).
class PublicController < ActionController::Base
  include Localized

  APP_PATH = "/app"

  layout "public"
  after_action :keep_out_of_search, unless: :indexable?

  helper_method :app_url, :indexable?, :page_url

  private

  # The app's web build, on the same origin (WebClient). It starts in the
  # page's language (mobile/lib/language.web.ts reads ?lng=).
  def app_url
    I18n.locale == :ru ? APP_PATH : "#{APP_PATH}?lng=#{I18n.locale}"
  end

  def page_url
    request.original_url.split("?").first
  end

  # Search engines see the site only once the owner opens it up
  # (SEO_INDEXING=on, the same switch as the sibling products).
  def indexable?
    ENV["SEO_INDEXING"] == "on"
  end

  def keep_out_of_search
    response.headers["X-Robots-Tag"] = "noindex, nofollow"
  end
end
