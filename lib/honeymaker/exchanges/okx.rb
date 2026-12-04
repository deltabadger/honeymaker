# frozen_string_literal: true

module Honeymaker
  module Exchanges
    class Okx < Exchange
      BASE_URL = "https://openapi.okx.com"

      def get_tickers_info
        with_rescue do
          response = connection.get("/api/v5/public/instruments") do |req|
            req.params = { instType: "SPOT" }
          end

          response.body["data"].filter_map do |product|
            base = product["baseCcy"].to_s
            quote = product["quoteCcy"].to_s
            next if base.empty? || quote.empty?

            {
              ticker: product["instId"],
              base: base,
              quote: quote,
              # minSz is in base; OKX has no notional floor for spot.
              minimum_base_size: product["minSz"]&.to_s,
              minimum_quote_size: "0",
              maximum_base_size: product["maxLmtSz"]&.to_s,
              maximum_quote_size: nil,
              base_decimals: Utils.decimals(product["lotSz"]),
              quote_decimals: Utils.decimals(product["tickSz"]),
              price_decimals: Utils.decimals(product["tickSz"]),
              available: true,
              trading_enabled: product["state"] == "live" && decimal_step?(product["lotSz"]) && decimal_step?(product["tickSz"])
            }
          end
        end
      end

      def get_bid_ask(symbol)
        with_rescue do
          response = connection.get("/api/v5/market/ticker") do |req|
            req.params = { instId: symbol }
          end

          data = response.body["data"].first
          {
            bid: BigDecimal(data["bidPx"]),
            ask: BigDecimal(data["askPx"])
          }
        end
      end

      private

      # Decimal places express only a step of 10^-n (n >= 0): a pair stepping by 0.05 or 10 is listed, not tradable.
      def decimal_step?(step)
        step = BigDecimal(step.to_s)
        step.positive? && step == BigDecimal("1e-#{Utils.decimals(step.to_s("F"))}")
      rescue ArgumentError, TypeError
        false
      end

      def connection
        @connection ||= build_connection(BASE_URL, content_type_match: //)
      end
    end
  end
end
