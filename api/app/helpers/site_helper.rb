# frozen_string_literal: true

# The site's frame after sign-in: what is in the navigation and where it goes.
module SiteHelper
  # The sections, in the app's order, each a page of this site.
  def site_sections
    [
      { key: :dashboard, icon: "home", path: dashboard_path },
      { key: :transactions, icon: "list", path: transactions_path },
      { key: :accounts, icon: "credit-card", path: accounts_path },
      { key: :analytics, icon: "pie-chart", path: analytics_path },
      { key: :budgets, icon: "wallet", path: budgets_path },
      { key: :goals, icon: "target", path: goals_path },
      { key: :recurring, icon: "repeat", path: recurring_transactions_path },
      { key: :categories, icon: "tag", path: categories_path },
      { key: :settings, icon: "settings", path: settings_path }
    ]
  end

  # The bar at the bottom of a phone: four sections and «Ещё» for the rest.
  def phone_tabs
    sections = site_sections.index_by { |s| s[:key] }
    [ sections[:dashboard], sections[:transactions], :new, sections[:analytics], { key: :more, icon: "ellipsis", path: more_path } ]
  end

  # A new operation. Opened from the home page, it comes back there; from
  # anywhere else, to the operations list.
  def new_transaction_path_for(type = nil)
    new_transaction_path(type: type, return_to: (request.fullpath if controller_name == "dashboards"))
  end

  def current_section?(key)
    content_for(:section).to_s == key.to_s
  end
end
