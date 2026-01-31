# frozen_string_literal: true

namespace :recurring_transactions do
  desc "Process all due recurring transactions"
  task process: :environment do
    puts "Processing due recurring transactions..."

    count = 0
    errors = 0

    RecurringTransaction.due.find_each do |recurring|
      puts "  Processing: #{recurring.description} (#{recurring.amount} #{recurring.currency})"
      recurring.create_transaction!
      count += 1
    rescue StandardError => e
      errors += 1
      puts "  ERROR: Failed to process #{recurring.id} - #{e.message}"
    end

    puts "Completed: #{count} transactions created, #{errors} errors"
  end

  desc "Show upcoming recurring transactions for the next 7 days"
  task upcoming: :environment do
    puts "Upcoming recurring transactions (next 7 days):"
    puts "-" * 60

    upcoming = RecurringTransaction
      .active
      .where("next_date <= ?", 7.days.from_now)
      .order(:next_date)

    if upcoming.empty?
      puts "No upcoming recurring transactions."
    else
      upcoming.each do |recurring|
        status = recurring.next_date <= Date.current ? "[DUE]" : ""
        puts format(
          "  %s %-20s %10.2f %s - Next: %s %s",
          recurring.transaction_type == "expense" ? "-" : "+",
          recurring.description.truncate(20),
          recurring.amount,
          recurring.currency,
          recurring.next_date.strftime("%Y-%m-%d"),
          status
        )
      end
    end

    puts "-" * 60
    puts "Total: #{upcoming.count} upcoming transactions"
  end
end
