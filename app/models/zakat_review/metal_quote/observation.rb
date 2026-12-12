class ZakatReview::MetalQuote::Observation < ApplicationRecord
  self.table_name = "zakat_metal_quote_observations"

  def self.fresh_payload?(row, date)
    row["date"] == date.iso8601 && fresh_timestamp?(Time.iso8601(row.fetch("quoted_at")))
  rescue ArgumentError, KeyError
    false
  end

  def self.fresh_timestamp?(time)
    time.between?(ZakatReview::MetalQuote::MAX_QUOTE_AGE.ago, Time.current)
  end

  def self.store(rows)
    return if rows.empty?

    records = rows.map do |row|
      market, basis, metal, date, quoted_at = row.values_at("market", "basis", "metal", "date", "quoted_at")
      { market: market, basis: basis, metal: metal, quoted_on: date,
        quoted_at: quoted_at || Date.iso8601(date).in_time_zone, payload: row }
    end
    upsert_all(records, unique_by: :index_zakat_metal_quote_observations_by_day,
      on_duplicate: Arel.sql(<<~SQL.squish))
        quoted_at = EXCLUDED.quoted_at, payload = EXCLUDED.payload
        WHERE EXCLUDED.quoted_at > zakat_metal_quote_observations.quoted_at
      SQL
  end
end
