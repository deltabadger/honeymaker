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

          okx_data(response).filter_map do |product|
            lot = step_of(product["lotSz"])
            tick = step_of(product["tickSz"])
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
              base_decimals: step_decimals(lot),
              quote_decimals: step_decimals(tick),
              price_decimals: step_decimals(tick),
              available: true,
              trading_enabled: product["state"] == "live" && decimal_step?(lot) && decimal_step?(tick)
            }
          end
        end
      end

      def get_bid_ask(symbol)
        with_rescue do
          response = connection.get("/api/v5/market/ticker") do |req|
            req.params = { instId: symbol }
          end

          data = okx_data(response).first or raise "OKX has no ticker for #{symbol}"
          {
            bid: BigDecimal(data["bidPx"]),
            ask: BigDecimal(data["askPx"])
          }
        end
      end

      private

      # OKX answers some errors with HTTP 200 and a nonzero `code` (50011 rate limit, with empty `data`): a failure, not
      # an empty catalogue.
      def okx_data(response)
        body = response.body
        raise "OKX API error #{body["code"]}: #{body["msg"]}" unless body["code"].to_s == "0"

        body["data"]
      end

      # A step as a finite positive number, read in any notation ("0.00000001", "1e-8"); else nil. A row with such a step
      # has no decimals (data-api skips it) and does not trade, and the rest of the catalogue still reads.
      def step_of(raw)
        step = BigDecimal(raw.to_s)
        step if step.finite? && step.positive?
      rescue ArgumentError, TypeError, FloatDomainError
        nil
      end

      def step_decimals(step)
        step&.scale
      end

      # Decimal places express only a step of 10^-n (n >= 0): a pair stepping by 0.05 or 10 is listed, not tradable.
      def decimal_step?(step)
        !step.nil? && step == BigDecimal("1e-#{step_decimals(step)}")
      end

      def connection
        @connection ||= build_connection(BASE_URL, content_type_match: //)
      end
    end
  end
end
