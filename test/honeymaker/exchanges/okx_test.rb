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
    assert_equal %w[BTC-USDT ETH-EUR XYZ-USDT TEN-USDT], result.data.map { |t| t[:ticker] }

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

    # A lot of 10 is a power of ten, but zero decimal places would still allow 11.
    ten = @exchange.get_tickers_info.data.find { |t| t[:ticker] == "TEN-USDT" }
    refute ten[:trading_enabled]
  end

  def test_trailing_zeros_still_read_as_a_decimal_step
    stub_connection({ "code" => "0", "data" => [{ "instId" => "A-B", "baseCcy" => "A", "quoteCcy" => "B", "state" => "live",
                                                  "lotSz" => "0.0100", "tickSz" => "1.0", "minSz" => "1" }] })

    a = @exchange.get_tickers_info.data.first
    assert a[:trading_enabled]
    assert_equal 2, a[:base_decimals]
    assert_equal 0, a[:price_decimals]
  end

  def test_get_bid_ask_parses_response
    stub_connection(load_fixture("okx_ticker.json"))

    result = @exchange.get_bid_ask("BTC-USDT")

    assert result.success?
    assert_equal BigDecimal("67123.4"), result.data[:bid]
    assert_equal BigDecimal("67125.6"), result.data[:ask]
  end

  def test_an_error_envelope_fails_instead_of_reading_as_an_empty_catalogue
    stub_connection({ "code" => "50011", "msg" => "Too Many Requests", "data" => [] })

    result = @exchange.get_tickers_info
    assert result.failure?
    assert_equal ["OKX API error 50011: Too Many Requests"], result.errors

    assert_equal ["OKX API error 50011: Too Many Requests"], @exchange.get_bid_ask("BTC-USDT").errors
  end

  def test_an_unknown_instrument_has_no_bid_ask
    stub_connection({ "code" => "0", "msg" => "", "data" => [] })

    assert_equal ["OKX has no ticker for NOPE-USDT"], @exchange.get_bid_ask("NOPE-USDT").errors
  end

  def test_an_unreadable_step_disables_its_row_only
    row = ->(id, lot) { { "instId" => id, "baseCcy" => id, "quoteCcy" => "USDT", "state" => "live", "lotSz" => lot, "tickSz" => "0.1", "minSz" => "1" } }
    stub_connection({ "code" => "0", "data" => [row.("BLANK", ""), row.("DOT", "."), row.("NAN", "NaN"), row.("INF", "Infinity"), row.("EXP", "1e-8")] })

    result = @exchange.get_tickers_info
    assert result.success?
    by = result.data.to_h { |t| [t[:ticker], t] }
    %w[BLANK DOT NAN INF].each do |id|
      assert_nil by[id][:base_decimals], id
      refute by[id][:trading_enabled], id
    end
    assert by["EXP"][:trading_enabled]
    assert_equal 8, by["EXP"][:base_decimals]
  end

  private

  def stub_connection(body)
    response = stub(body: body)
    connection = stub
    connection.stubs(:get).returns(response)
    @exchange.instance_variable_set(:@connection, connection)
  end
end
