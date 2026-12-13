# frozen_string_literal: true

require 'rails_helper'

# A user must not be able to point their records at another user's account or category.
RSpec.describe OwnedReferences do
  let(:user) { create(:user) }
  let(:other) { create(:user) }
  let(:my_category) { create(:category, user: user, category_type: :expense) }
  let(:their_category) { create(:category, user: other, category_type: :expense) }
  let(:their_account) { create(:account, user: other, balance: 10_000) }

  it "rejects a transaction on someone else's account and leaves their balance alone" do
    transaction = build(:transaction, user: user, category: my_category, account: their_account, amount: 500)

    expect(transaction).not_to be_valid
    expect(transaction.errors[:account]).to include('must belong to the same user')
    expect { transaction.save }.not_to(change { their_account.reload.balance })
  end

  it 'still accepts a transaction on your own account' do
    mine = create(:account, user: user)
    expect(build(:transaction, user: user, category: my_category, account: mine)).to be_valid
  end

  it "rejects a recurring transaction with someone else's account or category" do
    recurring = build(:recurring_transaction, user: user, category: their_category, account: their_account)

    expect(recurring).not_to be_valid
    expect(recurring.errors.attribute_names).to include(:account, :category)
  end

  it "rejects a budget for someone else's category" do
    budget = build(:budget, user: user, category: their_category)

    expect(budget).not_to be_valid
    expect(budget.errors[:category]).to include('must belong to the same user')
  end

  it "rejects a subcategory under someone else's category" do
    sub = build(:category, user: user, category_type: :expense, parent: their_category)

    expect(sub).not_to be_valid
    expect(sub.errors[:parent]).to include('must belong to the same user')
  end
end
