# frozen_string_literal: true

require "rails_helper"

# Balances under operations that happen at once: the site, the app, the import
# key and the recurring job all write them. Real threads on real connections,
# so no test transaction around them: what is created here is erased here.
RSpec.describe "Balances under concurrent operations" do # rubocop:disable RSpec/DescribeClass
  self.use_transactional_tests = false

  let!(:user) { create(:user) }
  let!(:card) { create(:account, user: user, balance: 1_000) }
  let!(:cash) { create(:account, user: user, balance: 1_000) }
  let!(:food) { create(:category, user: user) }

  after { user.erase! }

  # The pool has 5 connections; this thread may hold one.
  THREADS = 4

  # Each block on its own connection. What `prepare` returns is read before any
  # of them writes, which is what two requests arriving together see.
  def at_once(count = THREADS, prepare: ->(_) { })
    ready = Queue.new
    go = Queue.new
    threads = count.times.map do |index|
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          held = prepare.call(index)
          ready << true
          go.pop
          yield(index, held)
        rescue StandardError => e
          e
        end
      end
    end
    count.times { ready.pop }
    count.times { go << true }
    # Every thread is through before anything is raised. "Already gone" is an
    # answer (the second delete of the same row), not a failure.
    results = threads.map(&:value)
    failure = results.grep(StandardError).grep_v(ActiveRecord::RecordNotFound).first
    raise failure if failure

    results
  end

  def balance(account) = Account.find(account.id).balance

  def expense(amount, account: card)
    Transaction.create!(user_id: user.id, category_id: food.id, account_id: account.id, transaction_type: :expense,
                        amount: amount, currency: "KZT", transaction_date: Date.current)
  end

  def transfer(amount, from: card, to: cash)
    Transfer.create!(user_id: user.id, from_account_id: from.id, to_account_id: to.id, amount: amount,
                     currency: "KZT", transfer_date: Date.current)
  end

  describe "operations" do
    it "counts every expense added at once" do
      at_once { 10.times { expense(1) } }

      expect(balance(card)).to eq 960
    end
  end

  describe "transfers" do
    it "moves every transfer made at once, in both directions, without a deadlock" do
      at_once { |i| 10.times { i.even? ? transfer(3) : transfer(1, from: cash, to: card) } }

      expect([ balance(card), balance(cash) ]).to eq [ 960, 1_040 ]
    end
  end

  describe "goals" do  end

  describe "recurring operations" do  end
end
