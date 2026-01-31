# frozen_string_literal: true

class ExchangeRate < ApplicationRecord
  SUPPORTED_CURRENCIES = %w[KZT USD].freeze

  # Fallback rates when API is unavailable
  FALLBACK_RATES = {
    ["USD", "KZT"] => 450.0,
    ["KZT", "USD"] => 1.0 / 450.0
  }.freeze

  API_TIMEOUT = 10 # seconds

  # Validations
  validates :from_currency, :to_currency, presence: true, inclusion: { in: SUPPORTED_CURRENCIES }
  validates :rate, presence: true, numericality: { greater_than: 0 }
  validates :date, presence: true
  validates :from_currency, uniqueness: { scope: [:to_currency, :date] }

  # Scopes
  scope :latest, -> { order(date: :desc).first }
  scope :for_pair, ->(from, to) { where(from_currency: from, to_currency: to) }

  class << self
    def convert(amount, from_currency, to_currency)
      return amount if from_currency == to_currency

      rate = get_rate(from_currency, to_currency)
      (amount * rate).round(2)
    end

    def get_rate(from_currency, to_currency)
      # Try to get from database first
      rate_record = for_pair(from_currency, to_currency).order(date: :desc).first

      if rate_record && rate_record.date == Date.current
        return rate_record.rate
      end

      # Fetch fresh rate
      fetch_and_store_rate(from_currency, to_currency)
    end

    def fetch_and_store_rate(from_currency, to_currency)
      rate = fetch_rate_from_api(from_currency, to_currency)

      create_or_update_rate(from_currency, to_currency, rate)
      rate
    end

    def refresh_all_pairs
      pairs = SUPPORTED_CURRENCIES.permutation(2).to_a

      pairs.each do |from, to|
        fetch_and_store_rate(from, to)
        Rails.logger.info "[ExchangeRate] Refreshed #{from} -> #{to}"
      rescue StandardError => e
        Rails.logger.error "[ExchangeRate] Failed to refresh #{from} -> #{to}: #{e.message}"
      end
    end

    private

    def fetch_rate_from_api(from_currency, to_currency)
      api_config = Rails.application.config.exchange_rate_api
      api_key = api_config[:key]

      if api_key.blank?
        Rails.logger.warn "[ExchangeRate] No API key configured, using fallback rate"
        return fallback_rate(from_currency, to_currency)
      end

      url = "#{api_config[:base_url]}/#{api_key}/pair/#{from_currency}/#{to_currency}"

      begin
        response = HTTParty.get(url, timeout: API_TIMEOUT)

        if response.success? && response["result"] == "success"
          rate = response["conversion_rate"]
          Rails.logger.info "[ExchangeRate] Fetched rate from API: #{from_currency} -> #{to_currency} = #{rate}"
          rate.to_f
        else
          error_type = response["error-type"] || "unknown"
          Rails.logger.error "[ExchangeRate] API error: #{error_type}"
          fallback_rate(from_currency, to_currency)
        end
      rescue Net::OpenTimeout, Net::ReadTimeout => e
        Rails.logger.error "[ExchangeRate] API timeout: #{e.message}"
        fallback_rate(from_currency, to_currency)
      rescue HTTParty::Error, StandardError => e
        Rails.logger.error "[ExchangeRate] API request failed: #{e.message}"
        fallback_rate(from_currency, to_currency)
      end
    end

    def fallback_rate(from_currency, to_currency)
      # First try to get the most recent rate from database
      cached_rate = for_pair(from_currency, to_currency).order(date: :desc).first
      if cached_rate
        Rails.logger.info "[ExchangeRate] Using cached rate from #{cached_rate.date}: #{cached_rate.rate}"
        return cached_rate.rate
      end

      # Use hardcoded fallback
      rate = FALLBACK_RATES[[from_currency, to_currency]]
      if rate
        Rails.logger.info "[ExchangeRate] Using hardcoded fallback rate: #{rate}"
        return rate
      end

      # Default to 1.0 if no fallback available
      Rails.logger.warn "[ExchangeRate] No fallback available for #{from_currency} -> #{to_currency}, using 1.0"
      1.0
    end

    def create_or_update_rate(from_currency, to_currency, rate)
      record = find_or_initialize_by(
        from_currency: from_currency,
        to_currency: to_currency,
        date: Date.current
      )
      record.update!(rate: rate)
    end
  end
end
