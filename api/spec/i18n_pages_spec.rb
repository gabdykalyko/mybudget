# frozen_string_literal: true

require "rails_helper"

# The site is Russian, Kazakh and English: a key in one and not another shows
# "translation missing" to some of the visitors. pages.*.yml are the public
# pages, site.*.yml what only the signed-in site says, app.*.yml the texts it
# shares with the app (generated from mobile/locales, whose own check is
# scripts/check-i18n.mjs).
RSpec.describe "Site translations" do # rubocop:disable RSpec/DescribeClass
  def keys(file, locale)
    flatten = lambda do |value, prefix|
      case value
      when Hash then value.flat_map { |key, inner| flatten.call(inner, [ prefix, key ].compact.join(".")) }
      when Array then value.each_with_index.flat_map { |inner, i| flatten.call(inner, "#{prefix}[#{i}]") }
      else [ prefix ]
      end
    end
    flatten.call(YAML.load_file(Rails.root.join("config/locales/#{file}.#{locale}.yml")).fetch(locale), nil)
  end

  %w[pages site defaults].each do |file|
    %w[kk en].each do |locale|
      it "has the same #{file} keys, lists and list lengths in #{locale} as in Russian" do
        expect(keys(file, locale)).to match_array(keys(file, "ru"))
      end
    end
  end

  it "counts in Russian's four forms and Kazakh's two" do
    expect(I18n.t("app.accounts.accountsCount", count: 1, locale: :ru)).to eq "1 счёт"
    expect(I18n.t("app.accounts.accountsCount", count: 3, locale: :ru)).to eq "3 счёта"
    expect(I18n.t("app.accounts.accountsCount", count: 11, locale: :ru)).to eq "11 счетов"
    expect(I18n.t("app.accounts.accountsCount", count: 22, locale: :ru)).to eq "22 счёта"
    expect(I18n.t("app.accounts.accountsCount", count: 5, locale: :kk)).to include("5")
  end
end
