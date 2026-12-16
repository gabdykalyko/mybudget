# frozen_string_literal: true

# What may appear of a request's parameters in the log (Rails writes
# "Parameters: {...}" at info, which production logs) and in a filtered query
# string. People's money and Telegram data never may (CLAUDE.md, "Rules"), so
# this is an allowlist, not a list of secrets: every key except the ones below
# is replaced with [FILTERED], and a filtered key that holds a hash hides it
# whole (`transaction`, `message`, `callback_query`). A new form field is
# therefore hidden until someone adds it here on purpose.
#
# A Regexp, not a block: a block can only change string values in place, and
# an amount or a Telegram id arrives as a number.
loggable = %w[
  controller action format locale id page per_page type period months
  account_id category_id
].freeze

Rails.application.config.filter_parameters += [
  /\A(?!(?:#{loggable.map { |key| Regexp.escape(key) }.join("|")})\z)/
]
