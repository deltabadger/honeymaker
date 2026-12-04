# frozen_string_literal: true

require "faraday"
require "faraday/net_http_persistent"
require "json"

require_relative "honeymaker/version"
require_relative "honeymaker/result"
require_relative "honeymaker/utils"
require_relative "honeymaker/floors"
require_relative "honeymaker/exchange"
require_relative "honeymaker/client"
require_relative "honeymaker/native"
require_relative "honeymaker/clients/binance"
require_relative "honeymaker/clients/binance_us"
require_relative "honeymaker/clients/kraken"
require_relative "honeymaker/clients/coinbase"
require_relative "honeymaker/clients/bybit"
require_relative "honeymaker/clients/mexc"
require_relative "honeymaker/clients/bitget"
require_relative "honeymaker/clients/kucoin"
require_relative "honeymaker/clients/bitvavo"
require_relative "honeymaker/clients/gemini"
require_relative "honeymaker/clients/bingx"
require_relative "honeymaker/clients/bitrue"
require_relative "honeymaker/clients/hyperliquid"
require_relative "honeymaker/clients/kraken_futures"
require_relative "honeymaker/exchanges/binance"
require_relative "honeymaker/exchanges/binance_us"
require_relative "honeymaker/exchanges/kraken"
require_relative "honeymaker/exchanges/coinbase"
require_relative "honeymaker/exchanges/mexc"
require_relative "honeymaker/exchanges/gemini"
require_relative "honeymaker/exchanges/bitvavo"
require_relative "honeymaker/exchanges/bitget"
require_relative "honeymaker/exchanges/bybit"
require_relative "honeymaker/exchanges/kucoin"
require_relative "honeymaker/exchanges/hyperliquid"
require_relative "honeymaker/exchanges/bingx"
require_relative "honeymaker/exchanges/bitrue"
require_relative "honeymaker/exchanges/okx"

if Honeymaker::Native.enabled?("kraken")
  Honeymaker::Native.load! # fail at boot, not at the first order
  require_relative "honeymaker/native/kraken"
end

module Honeymaker
  class Error < StandardError; end

  EXCHANGES = {
    "binance" => Exchanges::Binance,
    "binance_us" => Exchanges::BinanceUs,
    "kraken" => Native.enabled?("kraken") ? Native::KrakenExchange : Exchanges::Kraken,
    "coinbase" => Exchanges::Coinbase,
    "mexc" => Exchanges::Mexc,
    "gemini" => Exchanges::Gemini,
    "bitvavo" => Exchanges::Bitvavo,
    "bitget" => Exchanges::Bitget,
    "bybit" => Exchanges::Bybit,
    "kucoin" => Exchanges::Kucoin,
    "hyperliquid" => Exchanges::Hyperliquid,
    "bingx" => Exchanges::BingX,
    "bitrue" => Exchanges::Bitrue,
    "okx" => Exchanges::Okx
  }.freeze

  CLIENTS = {
    "binance" => Clients::Binance,
    "binance_us" => Clients::BinanceUs,
    "kraken" => Native.enabled?("kraken") ? Native::KrakenClient : Clients::Kraken,
    "coinbase" => Clients::Coinbase,
    "bybit" => Clients::Bybit,
    "mexc" => Clients::Mexc,
    "bitget" => Clients::Bitget,
    "kucoin" => Clients::Kucoin,
    "bitvavo" => Clients::Bitvavo,
    "gemini" => Clients::Gemini,
    "bingx" => Clients::BingX,
    "bitrue" => Clients::Bitrue,
    "hyperliquid" => Clients::Hyperliquid,
    "kraken_futures" => Clients::KrakenFutures
  }.freeze

  def self.backend(name)
    Native.enabled?(name) ? :native : :ruby
  end

  def self.exchange(name)
    klass = EXCHANGES[name.to_s]
    raise Error, "Unknown exchange: #{name}" unless klass
    klass.new
  end

  def self.client(name, **kwargs)
    klass = CLIENTS[name.to_s]
    raise Error, "Unknown exchange: #{name}" unless klass
    klass.new(**kwargs)
  end
end
