# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Transaction, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:account).optional }
    it { should belong_to(:category) }
  end

  describe 'validations' do
    it { should validate_presence_of(:amount) }
    it { should validate_numericality_of(:amount).is_greater_than(0) }
    it { should validate_presence_of(:currency) }
    it { should validate_inclusion_of(:currency).in_array(%w[KZT]) }
    it { should validate_presence_of(:transaction_date) }
    it { should validate_presence_of(:transaction_type) }
  end

  describe 'enums' do
    it { should define_enum_for(:transaction_type).with_values(expense: 0, income: 1) }
  end

  describe 'custom validations' do
    let(:user) { create(:user) }
    let(:other_user) { create(:user) }
    let(:category) { create(:category, user: other_user) }

    it 'validates category belongs to user' do
      transaction = build(:transaction, user: user, category: category)
      expect(transaction).not_to be_valid
      expect(transaction.errors[:category]).to include('must belong to the same user')
    end
  end

  describe 'callbacks' do
    let(:user) { create(:user) }
    let(:account) { create(:account, user: user, balance: 50_000) }
    let(:category) { create(:category, user: user, category_type: :expense) }

    context 'when creating expense transaction' do
      it 'subtracts amount from account balance' do
        create(:transaction, user: user, account: account, category: category, transaction_type: :expense, amount: 10_000)
        expect(account.reload.balance).to eq(40_000)
      end
    end

    context 'when creating income transaction' do
      let(:income_category) { create(:category, user: user, category_type: :income) }

      it 'adds amount to account balance' do
        create(:transaction, user: user, account: account, category: income_category, transaction_type: :income, amount: 5_000)
        expect(account.reload.balance).to eq(55_000)
      end
    end

    context 'when destroying transaction' do
      it 'reverts the balance change' do
        transaction = create(:transaction, user: user, account: account, category: category, transaction_type: :expense, amount: 10_000)
        expect(account.reload.balance).to eq(40_000)

        transaction.destroy
        expect(account.reload.balance).to eq(50_000)
      end
    end
  end

  describe 'scopes' do
    let(:user) { create(:user) }
    let(:category) { create(:category, user: user) }

    describe '.expenses' do
      it 'returns only expense transactions' do
        expense = create(:transaction, user: user, category: category, transaction_type: :expense)
        income_cat = create(:category, user: user, category_type: :income)
        create(:transaction, user: user, category: income_cat, transaction_type: :income)

        expect(Transaction.expenses).to eq([ expense ])
      end
    end

    describe '.by_date_range' do
      it 'returns transactions within date range' do
        create(:transaction, user: user, category: category, transaction_date: 1.week.ago)
        current = create(:transaction, user: user, category: category, transaction_date: Date.current)
        create(:transaction, user: user, category: category, transaction_date: 1.week.from_now)

        result = Transaction.by_date_range(Date.current - 1.day, Date.current + 1.day)
        expect(result).to eq([ current ])
      end
    end
  end
end
