# frozen_string_literal: true

class CategorySerializer
  include JSONAPI::Serializer

  attributes :id, :name, :category_type, :color, :icon, :is_default
end

