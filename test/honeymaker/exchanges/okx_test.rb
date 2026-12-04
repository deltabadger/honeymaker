# frozen_string_literal: true

require "test_helper"

# Fixtures follow the shapes in OKX's v5 docs (public instruments, market ticker).
class Honeymaker::Exchanges::OkxTest < Minitest::Test
  include FixtureHelper

  def setup
    @exchange = Honeymaker::Exchanges::Okx.new
  end

  def test_get_tickers_info_parses_response
    stub_connection(load_fixture("okx_instruments.json"))

    result = @exchange.get_tickers_info

    assert result.success?
    assert_equal %w[BTC-USDT ETH-EUR XYZ-USDT], result.data.map { |t| t[:ticker] }

    btc = result.data.first
    assert_equal "BTC", btc[:base]
    assert_equal "USDT", btc[:quote]
    assert_equal "0.00001", btc[:minimum_base_size]
    assert_equal "0", btc[:minimum_quote_size]
    assert_equal "9999999999", btc[:maximum_base_size]
    assert_equal 8, btc[:base_decimals]
    assert_equal 1, btc[:quote_decimals]
    assert_equal 1, btc[:price_decimals]
    assert btc[:available]
    assert btc[:trading_enabled]
  end

  def test_only_live_instruments_trade
    stub_connection(load_fixture("okx_instruments.json"))

    refute @exchange.get_tickers_info.data.find { |t| t[:ticker] == "ETH-EUR" }[:trading_enabled]
  end

  def test_a_step_decimals_cannot_express_does_not_trade
    stub_connection(load_fixture("okx_instruments.json"))

    xyz = @exchange.get_tickers_info.data.find { |t| t[:ticker] == "XYZ-USDT" }
    refute xyz[:trading_enabled]
    assert_equal 0, xyz[:base_decimals]
  end

  def test_get_bid_ask_parses_response
    stub_connection(load_fixture("okx_ticker.json"))

    result = @exchange.get_bid_ask("BTC-USDT")

    assert result.success?
    assert_equal BigDecimal("67123.4"), result.data[:bid]
    assert_equal BigDecimal("67125.6"), result.data[:ask]
  end

  private

  def stub_connection(body)
    response = stub(body: body)
    connection = stub
    connection.stubs(:get).returns(response)
    @exchange.instance_variable_set(:@connection, connection)
  end
end
