# frozen_string_literal: true

# The public pages: what people find by search or open from a link in a
# messenger, without an account and without JavaScript (ADR 0001,
# docs/decisions.md "Public pages on Rails"). Russian at the bare path, Kazakh
# under /kk and English under /en, the app's three languages. The product is
# the site after sign-in (ADR 0002), and the installed app on a phone.
#
# Not ApplicationController: that one is the JSON API (ActionController::API).
class PublicController < ActionController::Base
  include Localized

  layout "public"
  after_action :keep_out_of_search, unless: :indexable?

  helper_method :app_url, :indexable?, :page_url

  private

  # "Open the app": the site's dashboard in the page's language; a visitor
  # signs in first and lands there. A phone with the app installed opens the
  # app instead (AppLinksController claims /dashboard).
  def app_url
    dashboard_path(locale: I18n.locale == :ru ? nil : I18n.locale)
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
