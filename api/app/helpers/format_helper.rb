# frozen_string_literal: true

# Amounts and dates the way the app shows them (mobile/lib/format.ts), in the
# page's language: month names come from the shared texts (app.months).
module FormatHelper
  NBSP = " "
  MINUS = "−"

  # 1234567.5 → "1 234 568 ₸" (whole tenge); sign: true puts a + on a positive.
  def money(amount, sign: false)
    value = amount.to_d
    rounded = value.abs.round
    grouped = rounded.to_i.to_s.gsub(/\B(?=(\d{3})+(?!\d))/, NBSP)
    prefix = if value.negative? && rounded.positive? then MINUS
    elsif sign && rounded.positive? then "+"
    else ""
    end
    "#{prefix}#{grouped}#{NBSP}₸"
  end

  # An operation's amount, signed by its type: "−5 000 ₸", "+120 000 ₸".
  def signed_money(amount, type)
    type.to_s == "expense" ? money(-amount.to_d) : money(amount, sign: true)
  end

  # "15 дек", "15 жел", "Dec 15"; with the year when asked.
  def day(date, year: false)
    date = date.to_date
    month = t("app.months.short")[date.month - 1]
    text = I18n.locale == :en ? "#{month} #{date.day}" : "#{date.day} #{month}"
    year ? "#{text} #{date.year}" : text
  end

  # "15 декабря" for a heading.
  def day_long(date)
    date = date.to_date
    month = t("app.months.genitive")[date.month - 1]
    I18n.locale == :en ? "#{month} #{date.day}" : "#{date.day} #{month}"
  end

  # "2026-12" → "дек"; long: "Декабрь 2026".
  def month_name(period, long: false)
    year, month = period.to_s.split("-").map(&:to_i)
    name = t(long ? "app.months.long" : "app.months.short")[(month || 1) - 1]
    long ? "#{name} #{year}" : name
  end

  # 12.5 → "12,5%" ("12.5%" in English).
  def percent(value)
    "#{number_with_precision(value, precision: 1, strip_insignificant_zeros: true, separator: (I18n.locale == :en ? "." : ","))}%"
  end
end
