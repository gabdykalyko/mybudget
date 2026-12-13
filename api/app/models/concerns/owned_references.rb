# frozen_string_literal: true

# Every id a user sends (account_id, category_id, parent_id...) must point at their own record.
# Without this, a crafted request could attach someone else's account to your transaction
# and move their balance, or show their category names in your budget.
module OwnedReferences
  extend ActiveSupport::Concern

  class_methods do
    def validates_owned(*associations)
      validate do
        associations.each do |name|
          record = public_send(name)
          next if record.nil? || record.user_id == user_id

          errors.add(name, 'must belong to the same user')
        end
      end
    end
  end
end
