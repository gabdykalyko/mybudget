# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Transfer, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should belong_to(:from_account).class_name('Account') }
    it { should belong_to(:to_account).class_name('Account') }
  end

  describe 'validations' do
    it { should validate_presence_of(:amount) }
    it { should validate_numericality_of(:amount).is_greater_than(0) }
    it { should validate_presence_of(:currency) }
    it { should validate_inclusion_of(:currency).in_array(%w[KZT]) }
    it { should validate_presence_of(:transfer_date) }
  end

  describe 'custom validations' do
    let(:user) { create(:user) }
    let(:from_account) { create(:account, user: user, balance: 50_000) }
    let(:to_account) { create(:account, user: user, balance: 10_000) }

    context 'accounts must differ' do
      it 'is invalid when from and to accounts are the same' do
        transfer = Transfer.new(
          user: user,
          from_account: from_account,
          to_account: from_account,
          amount: 1000,
          currency: 'KZT',
          transfer_date: Date.current
        )
        expect(transfer).not_to be_valid
        expect(transfer.errors[:to_account]).to include('must be different from source account')
      end
    end

    context 'accounts belong to user' do
      let(:other_user) { create(:user) }
      let(:other_account) { create(:account, user: other_user) }

      it 'is invalid when from_account belongs to different user' do
        transfer = Transfer.new(
          user: user,
          from_account: other_account,
          to_account: to_account,
          amount: 1000,
          currency: 'KZT',
          transfer_date: Date.current
        )
        expect(transfer).not_to be_valid
        expect(transfer.errors[:from_account]).to include('must belong to the user')
      end

      it 'is invalid when to_account belongs to different user' do
        transfer = Transfer.new(
          user: user,
          from_account: from_account,
          to_account: other_account,
          amount: 1000,
          currency: 'KZT',
          transfer_date: Date.current
        )
        expect(transfer).not_to be_valid
        expect(transfer.errors[:to_account]).to include('must belong to the user')
      end
    end

    context 'sufficient balance' do
      it 'is invalid when amount exceeds from_account balance' do
        transfer = Transfer.new(
          user: user,
          from_account: from_account,
          to_account: to_account,
          amount: 100_000,
          currency: 'KZT',
          transfer_date: Date.current
        )
        expect(transfer).not_to be_valid
        expect(transfer.errors[:amount]).to include('exceeds available balance in source account')
      end

      it "does not compare with someone else's balance (the answer would tell it)" do
        strangers = create(:account, balance: 5_000)
        transfer = Transfer.new(user: user, from_account: strangers, to_account: to_account, amount: 10_000, currency: 'KZT', transfer_date: Date.current)

        expect(transfer).not_to be_valid
        expect(transfer.errors[:from_account]).to include('must belong to the user')
        expect(transfer.errors[:amount]).to be_empty
      end
    end
  end

  describe 'callbacks' do
    let(:user) { create(:user) }
    let(:from_account) { create(:account, user: user, balance: 50_000) }
    let(:to_account) { create(:account, user: user, balance: 10_000) }

    context 'when creating transfer' do
      it 'subtracts from source and adds to destination' do
        Transfer.create!(
          user: user,
          from_account: from_account,
          to_account: to_account,
          amount: 20_000,
          currency: 'KZT',
          transfer_date: Date.current
        )

        expect(from_account.reload.balance.to_i).to eq(30_000)
        expect(to_account.reload.balance.to_i).to eq(30_000)
      end
    end

    context 'when destroying transfer' do
      it 'reverts the balance changes' do
        transfer = Transfer.create!(
          user: user,
          from_account: from_account,
          to_account: to_account,
          amount: 20_000,
          currency: 'KZT',
          transfer_date: Date.current
        )

        expect(from_account.reload.balance.to_i).to eq(30_000)
        expect(to_account.reload.balance.to_i).to eq(30_000)

        transfer.destroy

        expect(from_account.reload.balance.to_i).to eq(50_000)
        expect(to_account.reload.balance.to_i).to eq(10_000)
      end
    end

    context 'when updating transfer' do
      it 'reverts old balances and applies new ones' do
        transfer = Transfer.create!(
          user: user,
          from_account: from_account,
          to_account: to_account,
          amount: 20_000,
          currency: 'KZT',
          transfer_date: Date.current
        )

        expect(from_account.reload.balance.to_i).to eq(30_000)
        expect(to_account.reload.balance.to_i).to eq(30_000)

        transfer.update!(amount: 10_000)

        expect(from_account.reload.balance.to_i).to eq(40_000)
        expect(to_account.reload.balance.to_i).to eq(20_000)
      end
    end
  end

  describe 'scopes' do
    let(:user) { create(:user) }
    let(:from_account) { create(:account, user: user, balance: 100_000) }
    let(:to_account) { create(:account, user: user) }

    describe '.by_date_range' do
      it 'returns transfers within date range' do
        Transfer.create!(user: user, from_account: from_account, to_account: to_account, amount: 1000, currency: 'KZT', transfer_date: 1.week.ago)
        current = Transfer.create!(user: user, from_account: from_account, to_account: to_account, amount: 1000, currency: 'KZT', transfer_date: Date.current)
        Transfer.create!(user: user, from_account: from_account, to_account: to_account, amount: 1000, currency: 'KZT', transfer_date: 1.week.from_now)

        result = Transfer.by_date_range(Date.current - 1.day, Date.current + 1.day)
        expect(result).to eq([ current ])
      end
    end

    describe '.recent' do
      it 'returns transfers ordered by date descending' do
        old = Transfer.create!(user: user, from_account: from_account, to_account: to_account, amount: 1000, currency: 'KZT', transfer_date: 1.week.ago)
        recent = Transfer.create!(user: user, from_account: from_account, to_account: to_account, amount: 1000, currency: 'KZT', transfer_date: Date.current)

        expect(Transfer.recent.to_a).to eq([ recent, old ])
      end
    end
  end
end
