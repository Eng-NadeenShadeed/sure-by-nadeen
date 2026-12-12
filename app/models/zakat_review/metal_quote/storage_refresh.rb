class ZakatReview::MetalQuote::StorageRefresh
  def initialize(wholesale_quotes:, dated_spot_quotes:)
    @wholesale_quotes = wholesale_quotes
    @dated_spot_quotes = dated_spot_quotes
  end

  def call
    date = Date.current
    ZakatReview::MetalQuote::PROVIDERS.each do |market, provider|
      store_from(market) do
        rows = ZakatReview::MetalQuote.const_get(provider).fetch.select do |row|
          row["market"] == market && row["date"] <= date.iso8601 && Time.iso8601(row.fetch("quoted_at")) <= Time.current
        end
        ZakatReview::MetalQuote::Observation.store(rows)
        rows.any? { |row| ZakatReview::MetalQuote::Observation.fresh_payload?(row, date) }
      end
    end

    store_from(ZakatReview::MetalQuote::SOURCE_NAME) do
      rows = @wholesale_quotes.call
      ZakatReview::MetalQuote::Observation.store(rows)
      rows.any? { |row| row["date"] == date.iso8601 } || store_dated_spot(date)
    end
  end

  private
    def store_dated_spot(date)
      rows = @dated_spot_quotes.call(date)
      return false if rows.empty?

      ExchangeRate.insert_all(rows.map do |row|
        { from_currency: ZakatReview::MetalQuote::SYMBOLS.fetch(row.fetch("metal")), to_currency: "USD", rate: row.fetch("amount"), date: date }
      end, unique_by: :index_exchange_rates_on_base_converted_date_unique)
      ZakatReview::MetalQuote::Observation.store(rows)
      true
    end

    def store_from(source)
      return if yield

      DebugLogEntry.capture(category: "zakat", level: "warn", source: ZakatReview::MetalQuote.name,
        message: "No new dated metal quote from the provider", metadata: { provider: source })
    rescue StandardError => error
      DebugLogEntry.capture(category: "zakat", level: "error", source: ZakatReview::MetalQuote.name,
        message: "Could not refresh metal quotes (#{error.class.name})", metadata: { provider: source })
    end
end
