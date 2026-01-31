# frozen_string_literal: true

module Api
  module V1
    class ExchangeRatesController < BaseController
      def index
        render json: {
          rates: current_rates,
          supported_currencies: ExchangeRate::SUPPORTED_CURRENCIES,
          updated_at: Time.current
        }
      end

      def convert
        from = params[:from] || 'USD'
        to = params[:to] || 'KZT'
        amount = params[:amount].to_d

        converted = ExchangeRate.convert(amount, from, to)

        render json: {
          from: from,
          to: to,
          amount: amount.to_f,
          converted: converted.to_f,
          rate: ExchangeRate.get_rate(from, to)
        }
      end

      private

      def current_rates
        ExchangeRate::SUPPORTED_CURRENCIES.flat_map do |from|
          ExchangeRate::SUPPORTED_CURRENCIES.map do |to|
            next if from == to

            {
              from: from,
              to: to,
              rate: ExchangeRate.get_rate(from, to)
            }
          end
        end.compact
      end
    end
  end
end

