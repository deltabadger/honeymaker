# frozen_string_literal: true

module Honeymaker
  module Exchanges
    class Okx < Exchange
      BASE_URL = "https://openapi.okx.com"
      # Decimal places can only express a step that is a power of ten; a pair stepping by e.g. 0.05 is listed, not tradable.
      POWER_OF_TEN = /\A(?:0\.0*1|10*)(?:\.0*)?\z/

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
              trading_enabled: product["state"] == "live" &&
                POWER_OF_TEN.match?(product["lotSz"].to_s) && POWER_OF_TEN.match?(product["tickSz"].to_s)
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

      def connection
        @connection ||= build_connection(BASE_URL, content_type_match: //)
      end
    end
  end
end
