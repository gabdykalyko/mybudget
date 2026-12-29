# frozen_string_literal: true

class ProcessRecurringTransactionsJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "[RecurringTransactions] Starting to process due transactions"

    processed_count = 0
    error_count = 0

    RecurringTransaction.due.find_each do |recurring|
      process_recurring_transaction(recurring)
      processed_count += 1
    rescue StandardError => e
      error_count += 1
      Rails.logger.error "[RecurringTransactions] Failed to process recurring transaction #{recurring.id}: #{e.message}"
      Rails.logger.error e.backtrace.first(5).join("\n")
      Rails.error.report(e, handled: true, context: { recurring_transaction_id: recurring.id })
    end

    Rails.logger.info "[RecurringTransactions] Completed: #{processed_count} processed, #{error_count} errors"
  end

  private

  def process_recurring_transaction(recurring)
    # Ids only: a description or an amount never goes to the log (CLAUDE.md).
    Rails.logger.info "[RecurringTransactions] Processing recurring transaction #{recurring.id}"

    transaction = recurring.create_transaction!
    return unless transaction # another run has added it

    Rails.logger.info "[RecurringTransactions] Created transaction #{transaction.id} from recurring #{recurring.id}"
  end
end
