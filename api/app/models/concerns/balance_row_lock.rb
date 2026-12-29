# frozen_string_literal: true

# An edit or a delete undoes what the row did to the balances before doing it
# anew. What it did is read from the row itself, locked until the change is
# committed: the object in memory may be older than another request's edit, and
# a row that another request has deleted is not undone twice (RecordNotFound).
module BalanceRowLock
  private

  def lock_stored_row
    self.class.lock.find(id)
  end
end
