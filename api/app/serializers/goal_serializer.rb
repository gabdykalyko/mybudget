# frozen_string_literal: true

class GoalSerializer
  include JSONAPI::Serializer

  attributes :id, :name, :target_amount, :current_amount, :currency,
             :deadline, :color, :icon, :created_at
end

