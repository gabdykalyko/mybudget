# frozen_string_literal: true

# The pieces the site's forms share: a labelled field with the model's own
# refusal under it, inputs on the tokens, the colour and icon pickers the app
# has. Validation is the model's (STANDARDS §8: forms are plain Rails forms,
# errors in the same form).
module FormsHelper
  INPUT = "block w-full min-h-11 rounded-md border border-line bg-surface px-3 text-base text-text " \
          "placeholder:text-muted focus:border-accent focus:outline-none focus:ring-2 focus:ring-accent/30 " \
          "aria-[invalid=true]:border-expense"
  BUTTON = "inline-flex min-h-11 cursor-pointer items-center justify-center gap-2 rounded-md px-4 font-semibold no-underline"
  BUTTON_PRIMARY = "#{BUTTON} border-0 bg-accent text-accent-ink hover:opacity-90".freeze
  BUTTON_OUTLINE = "#{BUTTON} border border-line bg-surface text-text hover:bg-surface2".freeze
  BUTTON_DANGER = "#{BUTTON} border border-expense bg-transparent text-expense hover:bg-expense-soft".freeze
  BUTTON_GHOST = "#{BUTTON} border-0 bg-transparent text-muted hover:text-text".freeze
  GOAL_ICONS = %w[target piggy-bank plane home car laptop smartphone graduation-cap gift heart-pulse bike shirt gamepad-2 banknote trending-up circle].freeze
  CATEGORY_ICONS = %w[utensils shopping-cart car home smartphone gamepad-2 shirt heart-pulse graduation-cap bike laptop plane gift banknote trending-up circle].freeze

  # The colours a person picks from (design/tokens.json, via build-tokens).
  def swatches
    @swatches ||= YAML.load_file(Rails.root.join("config/swatches.yml"))
  end

  # A label, the input the block draws, and what the model said about it.
  def field(record, attribute, label:, hint: nil, id: input_id(record, attribute), &block)
    messages = record.errors.messages_for(attribute)
    messages += record.errors.messages_for(attribute.to_s.delete_suffix("_id").to_sym) if attribute.to_s.end_with?("_id")
    tag.div(class: "flex flex-col gap-1.5") do
      safe_join([
        tag.label(label, for: id, class: "text-sm font-medium text-muted"),
        capture(messages.any?, &block),
        (tag.p(hint, class: "m-0 text-xs text-muted") if hint),
        *messages.map { |m| tag.p(m.upcase_first, class: "m-0 text-sm text-expense", role: "alert") }
      ].compact)
    end
  end

  # A group of choices (colours, icons, account types) with its legend and
  # what the model said about it.
  def choice_field(record, attribute, legend:, &block)
    messages = record.errors.messages_for(attribute)
    tag.fieldset(class: "m-0 flex min-w-0 flex-col gap-1.5 border-0 p-0") do
      safe_join([
        tag.legend(legend, class: "mb-1.5 p-0 text-sm font-medium text-muted"),
        capture(&block),
        *messages.map { |m| tag.p(m.upcase_first, class: "m-0 text-sm text-expense", role: "alert") }
      ])
    end
  end

  def input_id(record, attribute)
    "#{record.model_name.param_key}_#{attribute}"
  end

  # What the model said about the record as a whole (and about fields the
  # form does not show).
  def form_errors(record, shown: [])
    messages = record.errors.reject { |e| shown.include?(e.attribute) || shown.include?(:"#{e.attribute}_id") }.map(&:full_message)
    return if messages.empty?

    tag.div(class: "flex items-start gap-2 rounded-md bg-expense-soft p-3 text-sm text-expense", role: "alert") do
      safe_join([ icon("alert-circle", size: 16, class: "mt-0.5 shrink-0"), tag.div(safe_join(messages.map { |m| tag.p(m, class: "m-0") })) ])
    end
  end

  # 12345.5 → "12345.5"; what was typed goes back into the field as it was.
  def amount_value(value)
    return "" if value.blank?
    return value if value.is_a?(String)

    value.to_d == value.to_d.truncate ? value.to_d.to_i.to_s : value.to_d.to_s("F")
  end

  # Categories for a select: each top-level one, then its subcategories
  # indented under it (the app's categoryOptions).
  def category_choices(categories)
    Array(categories).flat_map do |parent|
      [ [ parent.name, parent.id ], *parent.subcategories.sort_by(&:name).map { |sub| [ "\u00A0\u00A0\u00A0\u00A0#{sub.name}", sub.id ] } ]
    end
  end

  # Accounts for a select, with what is on each (the app's accountOptions).
  def account_choices(accounts)
    accounts.map { |account| [ "#{account.name} · #{money(account.balance)}", account.id ] }
  end

  # Expense / income as two radio pills, like the app's segmented control.
  def segmented(form, attribute, options, **data)
    tag.div(class: "grid grid-flow-col auto-cols-fr gap-1 rounded-md bg-surface2 p-1", role: "radiogroup") do
      safe_join(options.map do |value, label|
        tag.label(class: "relative flex min-h-10 cursor-pointer items-center justify-center rounded-[8px] px-3 text-sm font-medium text-muted has-[:checked]:bg-surface has-[:checked]:font-semibold has-[:checked]:text-text has-[:checked]:shadow-sm") do
          form.radio_button(attribute, value, class: "sr-only", data: data) + label
        end
      end)
    end
  end

  def color_picker(form, attribute)
    tag.div(class: "flex flex-wrap gap-2", role: "radiogroup") do
      safe_join(swatches.map do |color|
        tag.label(class: "relative flex size-9 cursor-pointer items-center justify-center rounded-full ring-offset-2 ring-offset-surface has-[:checked]:ring-2 has-[:checked]:ring-text has-[:focus-visible]:ring-2 has-[:focus-visible]:ring-accent",
                  style: "background-color: #{color}", title: color) do
          form.radio_button(attribute, color, class: "sr-only", "aria-label": color, data: { action: "preview#color" })
        end
      end)
    end
  end

  def icon_picker(form, attribute, icons = CATEGORY_ICONS)
    tag.div(class: "grid grid-cols-8 gap-1.5", role: "radiogroup") do
      safe_join(icons.map do |name|
        tag.label(class: "flex aspect-square cursor-pointer items-center justify-center rounded-md border border-line text-muted has-[:checked]:border-accent has-[:checked]:bg-accent-soft has-[:checked]:text-accent has-[:focus-visible]:ring-2 has-[:focus-visible]:ring-accent",
                  title: name) do
          form.radio_button(attribute, name, class: "sr-only", "aria-label": name, data: { action: "preview#icon" }) + icon(name)
        end
      end)
    end
  end
end
