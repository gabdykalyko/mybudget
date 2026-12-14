# frozen_string_literal: true

require "rails_helper"

# The public pages are Russian, Kazakh and English: a key in one and not
# another shows "translation missing" to some of the visitors.
RSpec.describe "Public page translations" do # rubocop:disable RSpec/DescribeClass
  def keys(locale)
    flatten = lambda do |value, prefix|
      case value
      when Hash then value.flat_map { |key, inner| flatten.call(inner, [ prefix, key ].compact.join(".")) }
      when Array then value.each_with_index.flat_map { |inner, i| flatten.call(inner, "#{prefix}[#{i}]") }
      else [ prefix ]
      end
    end
    flatten.call(YAML.load_file(Rails.root.join("config/locales/pages.#{locale}.yml")).fetch(locale), nil)
  end

  %w[kk en].each do |locale|
    it "has the same keys, lists and list lengths in #{locale} as in Russian" do
      expect(keys(locale)).to match_array(keys("ru"))
    end
  end
end
