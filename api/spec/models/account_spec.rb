# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Account, type: :model do
  describe 'associations' do
    it { should belong_to(:user) }
    it { should have_many(:transactions).dependent(:nullify) }
    it { should have_many(:recurring_transactions).dependent(:nullify) }
    it { should have_many(:outgoing_transfers).class_name('Transfer').with_foreign_key('from_account_id').dependent(:destroy) }
    it { should have_many(:incoming_transfers).class_name('Transfer').with_foreign_key('to_account_id').dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(50) }
    it { should validate_presence_of(:balance) }
    it { should validate_numericality_of(:balance) }
    it { should validate_presence_of(:currency) }
    it { should validate_inclusion_of(:currency).in_array(%w[KZT]) }
    it { should validate_presence_of(:color) }
    it { should validate_presence_of(:icon) }
  end

  describe 'enums' do
    it { should define_enum_for(:account_type).with_values(cash: 0, card: 1, savings: 2, investment: 3) }
  end

  describe '.move_balances!' do
    let(:card) { create(:account, balance: 10_000) }
    let(:cash) { create(:account, balance: 10_000) }

    it 'adds what each account is given' do
      Account.move_balances!(card.id => 5_000, cash.id => -3_000, nil => 100)

      expect([ card.reload.balance, cash.reload.balance ]).to eq [ 15_000, 7_000 ]
    end
  end

  describe 'scopes' do
    describe '.by_currency' do
      let!(:kzt_account) { create(:account, currency: 'KZT') }

      it 'returns accounts with specified currency' do
        expect(Account.by_currency('KZT')).to include(kzt_account)
      end
    end
  end
end
