# frozen_string_literal: true

# The site's frame after sign-in: what is in the navigation and where it goes.
module SiteHelper
  # The sections, in the app's order. Each is a page of this site, or, until
  # the site has one, the same screen of the app's web build under /app
  # (ADR 0002: a screen stays there until its page exists here).
  def site_sections
    [
      { key: :dashboard, icon: "home", path: dashboard_path },
      { key: :transactions, icon: "list", path: app_screen_path("transactions") },
      { key: :accounts, icon: "credit-card", path: app_screen_path("accounts") },
      { key: :analytics, icon: "pie-chart", path: app_screen_path("analytics") },
      { key: :categories, icon: "tag", path: app_screen_path("categories") },
      { key: :settings, icon: "settings", path: app_screen_path("settings") }
    ]
  end

  # The bar at the bottom of a phone: four sections and «Ещё» for the rest.
  def phone_tabs
    sections = site_sections.index_by { |s| s[:key] }
    [ sections[:dashboard], sections[:transactions], :new, sections[:analytics], { key: :more, icon: "ellipsis", path: more_path } ]
  end

  def new_transaction_path_for(type = nil)
    app_screen_path("transaction/new", type: type)
  end

  # The app's web build in the page's language (mobile/lib/language.web.ts
  # reads ?lng=).
  def app_screen_path(screen, **query)
    query[:lng] = I18n.locale unless I18n.locale == :ru
    query = query.compact
    "/app/#{screen}#{"?#{query.to_query}" if query.any?}"
  end

  def current_section?(key)
    content_for(:section).to_s == key.to_s
  end
end
