# frozen_string_literal: true

# The site's three languages by path: Russian at the bare path, Kazakh under
# /kk and English under /en (STANDARDS §6), for the public pages and the pages
# after sign-in alike. Every link on a page keeps its language.
module Localized
  extend ActiveSupport::Concern

  LOCALES = %i[ru kk en].freeze

  included do
    around_action :switch_locale
    helper_method :alternate_locale_urls
  end

  private

  def switch_locale(&action)
    locale = params[:locale].presence_in(%w[kk en]) || "ru"
    I18n.with_locale(locale, &action)
  end

  def default_url_options
    I18n.locale == :ru ? { locale: nil } : { locale: I18n.locale }
  end

  # The same page in each language, for hreflang and the switchers. The query
  # string stays (a filtered list in another language is the same list).
  def alternate_locale_urls
    LOCALES.index_with do |locale|
      url_for(request.path_parameters.merge(request.query_parameters).merge(locale: locale == :ru ? nil : locale, only_path: false))
    end
  end
end
