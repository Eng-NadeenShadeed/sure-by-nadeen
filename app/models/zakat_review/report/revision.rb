class ZakatReview::Report::Revision
  INTERNATIONAL_VERSION = 2

  def self.international_version(review)
    # PostgreSQL can reorder keys in quote records when persisting them as JSONB.
    if review.international_pricing? && (review.new_record? || review.snapshot["revision_version"] == INTERNATIONAL_VERSION)
      INTERNATIONAL_VERSION
    end
  end

  def initialize(review:, accounts:, rows:, hawl:, metal_lots:, historical_fx:)
    @review = review
    @accounts = accounts
    @rows = rows
    @hawl = hawl
    @metal_lots = metal_lots
    @historical_fx = historical_fx
    @answers = review.answers
  end

  def digest
    inputs = [ @rows.map { |row| row.except(:name) }, balance_history ]
    inputs << [ @hawl&.revision, canonical_answers ] unless @review.legacy_calculation?
    inputs << @metal_lots.rows if @metal_lots
    inputs << @historical_fx if @review.local_pricing?
    Digest::SHA256.hexdigest(inputs.to_json)
  end

  private
    def balance_history
      # Equal closing balances can conceal a past dip.
      history = Balance.where(account_id: @accounts.map(&:id), date: (@review.assessment_date - 355)..@review.assessment_date)
        .order(:account_id, :date, :currency).pluck(:account_id, :date, :currency, :end_balance, :end_cash_balance)
      # Investment accounts contribute their cash history unless their holdings are reviewed for trade.
      investment_ids = @accounts.select(&:investment?).map(&:id).to_set
      history.map do |account_id, date, currency, total, cash|
        reviewed_holdings = @review.expanded? && @answers.dig("accounts", account_id, "holdings_treatment") == "trade"
        [ account_id, date, currency, investment_ids.include?(account_id) && !reviewed_holdings ? nil : total, cash ]
      end
    end

    def canonical_answers
      inputs = @answers.except("confirmed", "fifo_confirmed", "accounts", "historical_fx").sort
      if @review.local_pricing? || self.class.international_version(@review)
        inputs = inputs.map { |key, value| [ key, canonical_value(value) ] }
      end
      accounts = @answers.fetch("accounts", {}).sort.map { |id, values| [ id, values.sort ] }
      [ inputs, accounts ]
    end

    def canonical_value(value)
      case value
      when Hash then value.sort.map { |key, entry| [ key, canonical_value(entry) ] }
      when Array then value.map { |entry| canonical_value(entry) }
      else value
      end
    end
end
