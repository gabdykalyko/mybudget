# frozen_string_literal: true

class BudgetSerializer
  include JSONAPI::Serializer

  attributes :id, :amount, :currency, :period, :start_date

  attribute :category do |budget|
    {
      id: budget.category.id,
      name: budget.category.name,
      color: budget.category.color,
      icon: budget.category.icon
    }
  end
end

