# frozen_string_literal: true

require 'rails_helper'

# How much one request may ask for: a monthly report goes back at most
# MAX_MONTHS, a page holds at most MAX_PER_PAGE rows, and a page below 1 is
# the first page instead of a negative OFFSET.
RSpec.describe 'API request limits', type: :request do
  let(:user) { create(:user) }
  let(:headers) { auth_headers(user) }

  describe 'GET /api/v1/analytics/by_period' do
    it 'goes back at most 36 months, however many are asked for' do
      get '/api/v1/analytics/by_period', params: { period: 'monthly', months: 1_000_000 }, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response.length).to eq(Api::V1::AnalyticsController::MAX_MONTHS)
    end

    it 'keeps the default for a missing, zero or negative count' do
      [ nil, 0, -5, 'abc' ].each do |months|
        get '/api/v1/analytics/by_period', params: { period: 'monthly', months: months }.compact, headers: headers
        expect(json_response.length).to eq(6)
      end
    end
  end

  describe 'GET /api/v1/analytics/trends' do
    it 'goes back at most 36 months' do
      get '/api/v1/analytics/trends', params: { months: 500 }, headers: headers

      expect(json_response['income'].length).to eq(36)
    end
  end

  describe 'GET /api/v1/transactions' do
    let(:category) { create(:category, user: user) }

    before { create_list(:transaction, 3, user: user, category: category) }

    it 'answers a page below 1 with the first page' do
      get '/api/v1/transactions', params: { page: -1 }, headers: headers

      expect(response).to have_http_status(:ok)
      expect(json_response.length).to eq(3)
    end

    it 'gives at most 100 rows a page' do
      stub_const('Api::V1::BaseController::MAX_PER_PAGE', 2)
      get '/api/v1/transactions', params: { per_page: 10_000 }, headers: headers

      expect(json_response.length).to eq(2)
    end
  end

  describe 'GET /api/v1/transfers' do
    it 'answers a page below 1 with the first page' do
      get '/api/v1/transfers', params: { page: 0, per_page: -3 }, headers: headers

      expect(response).to have_http_status(:ok)
    end
  end
end
