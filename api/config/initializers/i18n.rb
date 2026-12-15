# frozen_string_literal: true

# The site speaks Russian, Kazakh and English (the app's languages); Russian
# counts in four forms, so plurals follow config/locales/plurals.rb instead of
# Rails' "one or other".
require "i18n/backend/pluralization"
I18n::Backend::Simple.include(I18n::Backend::Pluralization)

Rails.application.config.i18n.available_locales = %i[ru kk en]
