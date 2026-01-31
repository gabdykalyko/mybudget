# frozen_string_literal: true

require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { should have_many(:categories).dependent(:destroy) }
    it { should have_many(:accounts).dependent(:destroy) }
    it { should have_many(:transactions).dependent(:destroy) }
    it { should have_many(:budgets).dependent(:destroy) }
    it { should have_many(:recurring_transactions).dependent(:destroy) }
    it { should have_many(:goals).dependent(:destroy) }
    it { should have_many(:transfers).dependent(:destroy) }
  end

  describe 'validations' do
    it { should validate_presence_of(:name) }
    it { should validate_length_of(:name).is_at_most(100) }
    it { should validate_presence_of(:default_currency) }
    it { should validate_inclusion_of(:default_currency).in_array(%w[KZT]) }
  end

  describe 'defaults' do
    it 'sets default_currency to KZT for new records' do
      user = User.new
      expect(user.default_currency).to eq('KZT')
    end
  end

  describe 'devise' do
    it 'is valid with valid attributes' do
      user = build(:user)
      expect(user).to be_valid
    end

    it 'is invalid without an email' do
      user = build(:user, email: nil)
      expect(user).not_to be_valid
    end

    it 'is invalid with a duplicate email' do
      create(:user, email: 'test@example.com')
      user = build(:user, email: 'test@example.com')
      expect(user).not_to be_valid
    end
  end
end
