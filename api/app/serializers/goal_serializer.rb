# frozen_string_literal: true

class GoalSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :currency, :deadline, :color, :icon, :created_at

  # Numbers, as every other amount in the API: a decimal column would
  # otherwise go out as a string ("500000.0").
  attribute :target_amount do |goal|
    goal.target_amount.to_f
  end

  attribute :current_amount do |goal|
    goal.current_amount.to_f
  end
end
