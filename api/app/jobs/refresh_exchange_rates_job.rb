# frozen_string_literal: true

class RefreshExchangeRatesJob < ApplicationJob
  queue_as :default

  def perform
    Rails.logger.info "[ExchangeRates] Starting rate refresh"

    ExchangeRate.refresh_all_pairs

    Rails.logger.info "[ExchangeRates] Rate refresh completed"
  end
end
