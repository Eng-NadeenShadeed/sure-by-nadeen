class ZakatReview::MetalQuote::Exchange
  LOOKBACK = ExchangeRate::Provided::NEAREST_RATE_LOOKBACK_DAYS

  def self.rate(from:, to:, date:, allow_jordan_reference: false)
    return [ BigDecimal("1") ] if from == to

    dates = (date - LOOKBACK)..date
    stored = ExchangeRate.find_stored_rate(from: from, to: to, date: date)
    if stored && dates.cover?(stored.date) && ExchangeRate.valid_rate?(stored.rate)
      return [ BigDecimal(stored.rate.to_s), stored.date, "Sure" ]
    end

    response = Provider::Frankfurter.new(timeout: 3, max_retries: 0)
      .fetch_exchange_rate(from: from, to: to, date: date)
    fx = response.data if response.success?
    if fx && fx.date && dates.cover?(fx.date) && ExchangeRate.valid_rate?(fx.rate)
      return [ BigDecimal(fx.rate.to_s), fx.date, "Frankfurter" ]
    end

    if allow_jordan_reference && from == "USD" && to == "JOD" && date >= Date.new(1995, 10, 1)
      # Central Bank of Jordan published middle rate for the USD peg.
      [ BigDecimal("0.709"), date, "Central Bank of Jordan" ]
    end
  end
end
