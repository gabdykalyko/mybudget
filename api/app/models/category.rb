# frozen_string_literal: true

class Category < ApplicationRecord
  belongs_to :user, optional: true
  has_many :transactions, dependent: :restrict_with_error
  has_many :budgets, dependent: :destroy
  has_many :recurring_transactions, dependent: :destroy

  # Enums
  enum :category_type, { expense: 0, income: 1 }

  # Validations
  validates :name, presence: true, length: { maximum: 50 }
  validates :color, presence: true, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: 'must be a valid hex color' }
  validates :icon, presence: true

  # Scopes
  scope :default_categories, -> { where(is_default: true) }
  scope :user_categories, ->(user_id) { where(user_id: user_id) }
  scope :available_for_user, ->(user_id) { where(user_id: [nil, user_id]).or(where(is_default: true)) }
  scope :expenses, -> { where(category_type: :expense) }
  scope :incomes, -> { where(category_type: :income) }

  # Default categories data
  DEFAULT_EXPENSE_CATEGORIES = [
    { name: 'Еда и рестораны', icon: 'utensils', color: '#ef4444' },
    { name: 'Продукты', icon: 'shopping-cart', color: '#f97316' },
    { name: 'Транспорт', icon: 'car', color: '#eab308' },
    { name: 'Жильё и ЖКХ', icon: 'home', color: '#84cc16' },
    { name: 'Связь и интернет', icon: 'smartphone', color: '#22c55e' },
    { name: 'Развлечения', icon: 'gamepad-2', color: '#14b8a6' },
    { name: 'Одежда', icon: 'shirt', color: '#06b6d4' },
    { name: 'Здоровье', icon: 'heart-pulse', color: '#0ea5e9' },
    { name: 'Образование', icon: 'graduation-cap', color: '#6366f1' },
    { name: 'Доставка еды', icon: 'bike', color: '#8b5cf6' },
    { name: 'Техника', icon: 'laptop', color: '#a855f7' },
    { name: 'Путешествия', icon: 'plane', color: '#d946ef' },
    { name: 'Подарки', icon: 'gift', color: '#ec4899' },
    { name: 'Другое', icon: 'circle', color: '#6b7280' }
  ].freeze

  DEFAULT_INCOME_CATEGORIES = [
    { name: 'Зарплата', icon: 'banknote', color: '#22c55e' },
    { name: 'Фриланс', icon: 'laptop', color: '#14b8a6' },
    { name: 'Инвестиции', icon: 'trending-up', color: '#0ea5e9' },
    { name: 'Подарки', icon: 'gift', color: '#ec4899' },
    { name: 'Возврат', icon: 'rotate-ccw', color: '#8b5cf6' },
    { name: 'Другое', icon: 'circle', color: '#6b7280' }
  ].freeze

  def self.create_defaults_for_user(user)
    DEFAULT_EXPENSE_CATEGORIES.each do |cat|
      user.categories.create!(cat.merge(category_type: :expense, is_default: false))
    end

    DEFAULT_INCOME_CATEGORIES.each do |cat|
      user.categories.create!(cat.merge(category_type: :income, is_default: false))
    end
  end
end
