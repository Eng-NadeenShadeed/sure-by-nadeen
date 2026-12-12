require "test_helper"

class Zakat::MetalQuotesRefreshJobTest < ActiveJob::TestCase
  setup do
    travel_to Time.utc(2024, 6, 1, 15)
  end

  test "keeps sources separate from spot rates and serves stored quotes without fetching again" do
    stub_request(:get, ZakatReview::MetalQuote::Jordan::PAGE)
      .to_return(body: file_fixture("zakat_jordan_gold.html").read)
    stub_request(:get, ZakatReview::MetalQuote::FEED_URL).to_return(body: wholesale_feed)
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: Date.current, rate: 2800)

    assert_difference -> { ZakatReview::MetalQuote::Observation.count }, 3 do
      Zakat::MetalQuotesRefreshJob.perform_now
    end
    local = ZakatReview::MetalQuote.current(market: "JO", currency: "JOD", date: Date.current)
    assert_equal :local, local.status
    assert_equal ZakatReview::MetalQuote::Jordan::SOURCE, local.quote.dig("records", "gold", "source")
    token = ZakatReview::MetalQuote.sign(local.quote)
    assert_equal local.quote, ZakatReview::MetalQuote.verify(token, market: "JO", currency: "JOD", date: Date.current)
    reference = ZakatReview::MetalQuote.international(currency: "USD", date: Date.current)
    assert_equal "100.0", reference.dig("prices", "gold")
    assert_equal "Standard Bullion", reference.dig("records", "gold", "source")
    benchmark = ZakatReview::MetalQuote.benchmark(currency: "USD")
    assert_equal reference.fetch("prices"), benchmark.fetch("prices")
    assert_equal reference.dig("records", "gold", "quoted_at"), benchmark.fetch("quoted_at")
    assert_equal 2800, ExchangeRate.find_by!(from_currency: "XAU", to_currency: "USD", date: Date.current).rate
    assert_requested :get, ZakatReview::MetalQuote::Jordan::PAGE, times: 1
    assert_requested :get, ZakatReview::MetalQuote::FEED_URL, times: 1

    travel 2.days do
      historical = ZakatReview::MetalQuote.current(market: "JO", currency: "JOD", date: Date.current - 1)
      assert_equal :historical, historical.status
      assert_nil historical.quote
      assert_equal (Date.current - 2).iso8601, historical.previous.sole.fetch("date")
    end
  end

  test "provider outages keep the previous dated quote for display only" do
    rate_date = Date.current - 1
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: rate_date, rate: "3110.347685612")
    stub_request(:get, ZakatReview::MetalQuote::Jordan::PAGE).to_timeout
    stub_request(:get, ZakatReview::MetalQuote::FEED_URL).to_timeout
    stub_request(:get, %r{/rate/(XAU|XAG)/USD}).with(query: { date: Date.current.iso8601 }).to_return(status: 503)

    assert_no_difference -> { ExchangeRate.count } do
      Zakat::MetalQuotesRefreshJob.perform_now
    end

    assert_nil ZakatReview::MetalQuote.international(currency: "USD", date: Date.current)
    quote = ZakatReview::MetalQuote.previous(market: "international", date: Date.current, currency: "USD").sole
    assert_equal rate_date.iso8601, quote.fetch("date")
    assert_equal "3110.347685612", quote.fetch("amount")
  end

  test "persists exact dated spot fallback with its source when the wholesale feed is unavailable" do
    stub_request(:get, ZakatReview::MetalQuote::Jordan::PAGE).to_timeout
    stub_request(:get, ZakatReview::MetalQuote::FEED_URL).to_timeout
    date = Date.current.iso8601
    { "XAU" => 3110.34768, "XAG" => 31.1034768 }.each do |symbol, amount|
      stub_request(:get, %r{/rate/#{symbol}/USD}).with(query: { date: date })
        .to_return(body: { date: date, base: symbol, quote: "USD", rate: amount }.to_json)
    end

    assert_difference -> { ExchangeRate.where(from_currency: %w[XAU XAG]).count }, 2 do
      Zakat::MetalQuotesRefreshJob.perform_now
    end

    quote = ZakatReview::MetalQuote.international(currency: "USD", date: Date.current)
    assert_equal "100.0", quote.dig("prices", "gold")
    assert_equal "Frankfurter (XAU)", quote.dig("records", "gold", "source")
    assert_nil quote.dig("records", "gold", "quoted_at")
    assert_requested :get, %r{/rate/XAU/USD}, times: 1
  end

  private
    def wholesale_feed
      { unit: "USD per troy ounce", updated: 5.minutes.ago.iso8601,
        metals: [ { symbol: "XAU", bid: 3110.34768 }, { symbol: "XAG", bid: 31.1034768 } ] }.to_json
    end
end
