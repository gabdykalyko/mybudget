# frozen_string_literal: true

class CategorySerializer
  include JSONAPI::Serializer

  attributes :id, :name, :category_type, :color, :icon, :is_default, :parent_id

  attribute :subcategories do |object|
    if object.parent_id.nil? && object.subcategories.loaded?
      object.subcategories.map do |sub|
        {
          id: sub.id,
          name: sub.name,
          category_type: sub.category_type,
          color: sub.color,
          icon: sub.icon,
          is_default: sub.is_default,
          parent_id: sub.parent_id
        }
      end
    elsif object.parent_id.nil?
      object.subcategories.map do |sub|
        {
          id: sub.id,
          name: sub.name,
          category_type: sub.category_type,
          color: sub.color,
          icon: sub.icon,
          is_default: sub.is_default,
          parent_id: sub.parent_id
        }
      end
    end
  end
end

