# frozen_string_literal: true

# How many forms a count takes (config/initializers/i18n.rb turns plural rules
# on). Russian: 1 счёт, 2 счёта, 5 счетов, 1,5 счёта; Kazakh and English: one
# and other. The same forms i18next uses in the app.
{
  ru: {
    i18n: {
      plural: {
        keys: %i[one few many other],
        rule: lambda do |n|
          next :other unless n.is_a?(Integer)

          mod10 = n % 10
          mod100 = n % 100
          if mod10 == 1 && mod100 != 11 then :one
          elsif (2..4).cover?(mod10) && !(12..14).cover?(mod100) then :few
          else :many
          end
        end
      }
    }
  },
  kk: { i18n: { plural: { keys: %i[one other], rule: ->(n) { n == 1 ? :one : :other } } } },
  en: { i18n: { plural: { keys: %i[one other], rule: ->(n) { n == 1 ? :one : :other } } } }
}
