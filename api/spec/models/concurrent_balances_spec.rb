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

    it "gives the money back once when one operation is deleted twice" do
      operation = expense(100)

      at_once(prepare: ->(_) { Transaction.find(operation.id) }) { |_, held| held.destroy! }

      expect(balance(card)).to eq 1_000
    end

    it "keeps the balance true to the row when one operation is edited twice at once" do
      operation = expense(100)

      changes = [ { amount: 300 }, { account_id: cash.id } ]
      at_once(2, prepare: ->(_) { Transaction.find(operation.id) }) { |i, held| held.update!(changes[i]) }

      expect([ balance(card), balance(cash) ]).to eq [ 1_000, 700 ]
    end

    it "does not take the old amount out twice when edited and deleted at once" do
      operation = expense(100)

      at_once(2, prepare: ->(_) { Transaction.find(operation.id) }) do |i, held|
        i.zero? ? held.update!(amount: 500) : held.destroy!
      end

      expect(balance(card)).to eq 1_000
    end
  end

  describe "the import key" do
    let(:token) { "#{IntegrationToken::PREFIX}#{SecureRandom.hex(32)}" }
    let(:key) { SecureRandom.hex(16) }

    before { create(:integration_token, user: user, token: token) }

    # Each thread its own client, as separate requests arrive.
    def post_expense(client, key)
      client.post "/api/v1/import/expenses", as: :json, headers: { "Authorization" => "Bearer #{token}" },
                                             params: { expense: { key: key, account_id: card.id, category_id: food.id,
                                                                  amount: "10", date: Date.current.iso8601 } }
      client.response.status
    end

    def client = ActionDispatch::Integration::Session.new(Rails.application)

    it "counts every expense it adds at once, and a repeated key once" do
      clients = Array.new(THREADS) { client }
      keys = [ key, key, SecureRandom.hex(16), SecureRandom.hex(16) ]

      statuses = at_once { |i| post_expense(clients[i], keys[i]) }

      expect(statuses).to all(be_between(200, 201))
      expect(user.transactions.count).to eq 3
      expect(balance(card)).to eq 970
    end

    it "takes an expense back once when asked twice at once" do
      post_expense(client, key)
      clients = Array.new(2) { client }

      statuses = at_once(2) do |i|
        clients[i].delete "/api/v1/import/expenses/#{key}", headers: { "Authorization" => "Bearer #{token}" }
        clients[i].response.status
      end

      expect(statuses).to include(200)
      expect(statuses - [ 200, 404 ]).to be_empty
      expect(balance(card)).to eq 1_000
    end
  end

  describe "transfers" do
    it "moves every transfer made at once, in both directions, without a deadlock" do
      at_once { |i| 10.times { i.even? ? transfer(3) : transfer(1, from: cash, to: card) } }

      expect([ balance(card), balance(cash) ]).to eq [ 960, 1_040 ]
    end

    it "does not let two at once spend the same money" do
      made = at_once { transfer(600) && :made rescue :refused } # rubocop:disable Style/RescueModifier

      expect(made.count(:made)).to eq 1
      expect([ balance(card), balance(cash) ]).to eq [ 400, 1_600 ]
    end

    it "undoes a transfer once when it is deleted twice" do
      moved = transfer(100)

      at_once(prepare: ->(_) { Transfer.find(moved.id) }) { |_, held| held.destroy! }

      expect([ balance(card), balance(cash) ]).to eq [ 1_000, 1_000 ]
    end

    it "keeps both balances true to the row when one transfer is edited twice at once" do
      moved = transfer(100)

      at_once(prepare: ->(_) { Transfer.find(moved.id) }) { |i, held| held.update!(amount: 200 + i) }

      final = Transfer.find(moved.id).amount
      expect([ balance(card), balance(cash) ]).to eq [ 1_000 - final, 1_000 + final ]
    end
  end

  describe "goals" do
    it "counts every top-up made at once" do
      goal = create(:goal, user: user, current_amount: 0)

      at_once(prepare: ->(_) { Goal.find(goal.id) }) { |_, held| held.add_amount!(10) }

      expect(Goal.find(goal.id).current_amount).to eq 40
    end
  end

  describe "recurring operations" do
    it "adds a due one once when the job runs twice at once" do
      recurring = create(:recurring_transaction, :due, user: user, category: food, account: card, amount: 100)

      at_once(prepare: ->(_) { RecurringTransaction.find(recurring.id) }) { |_, held| held.create_transaction! }

      expect(user.transactions.count).to eq 1
      expect(balance(card)).to eq 900
      expect(RecurringTransaction.find(recurring.id).next_date).to eq Date.current + 1.month
    end
  end
end
