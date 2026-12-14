# frozen_string_literal: true

class BudgetSerializer
  include JSONAPI::Serializer

  attributes :id, :currency, :period, :start_date

  # Numbers, as every other amount in the API: a decimal column would
  # otherwise go out as a string ("50000.0").
  attribute :amount do |budget|
    budget.amount.to_f
  end

  attribute :category do |budget|
    {
      id: budget.category.id,
      name: budget.category.name,
      color: budget.category.color,
      icon: budget.category.icon
    }
  end
end
