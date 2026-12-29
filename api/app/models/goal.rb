# frozen_string_literal: true

class Goal < ApplicationRecord
  belongs_to :user

  # Validations
  validates :name, presence: true, length: { maximum: 100 }
  validates :target_amount, presence: true, numericality: { greater_than: 0 }
  validates :current_amount, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true, inclusion: { in: %w[KZT] }
  validates :color, presence: true, format: { with: /\A#[0-9A-Fa-f]{6}\z/, message: :hex_color }

  # Scopes
  scope :active, -> { where("current_amount < target_amount") }
  scope :completed, -> { where("current_amount >= target_amount") }
  scope :with_deadline, -> { where.not(deadline: nil) }

  # Added in the database, so two top-ups at once both count.
  def add_amount!(amount)
    self.class.where(id: id).update_counters(current_amount: amount, touch: true)
    reload
  end

  def progress_percentage
    return 0 if target_amount.zero?

    [ (current_amount / target_amount * 100).round(1), 100 ].min
  end

  def remaining_amount
    [ target_amount - current_amount, 0 ].max
  end

  def completed?
    current_amount >= target_amount
  end

  def days_remaining
    return nil unless deadline

    (deadline - Date.current).to_i
  end
end
