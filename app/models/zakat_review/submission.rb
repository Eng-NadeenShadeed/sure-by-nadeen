class ZakatReview::Submission
  attr_reader :review, :report, :metal_quote, :metal_quote_token, :indicative_quote, :indicative_report,
    :previous_quotes, :needs_confirmation

  def initialize(user:, date:, currency:, market:, answers:, metal_quote_token:)
    @user = user
    @date = date
    @currency = currency
    @market = market
    @answers = answers
    @metal_quote_token = metal_quote_token if market.present?
  end

  def submit(preview:, save_evidence:, reviewed_revision:)
    resolve_metal_quote if @market.present?
    answers = ZakatReview::MetalQuote.apply(@answers, quote: metal_quote, market: @market, currency: @currency, date: @date)
    @review = ZakatReview.new(user: @user, assessment_date: @date, currency: @currency,
      method_version: ZakatReview::LOCAL_PRICE_METHOD, answers: answers)
    if preview && @market.present? && @answers["gold_price"].blank? && answers["gold_price"].blank?
      reference_rates = indicative_reference_rates
    end

    ZakatReview.consistent_read do
      @report = ZakatReview::Report.new(review, @user, preview: preview || save_evidence)
      if indicative_quote
        @indicative_report = ZakatReview::Report.international_preview(review, @user,
          quote: indicative_quote, reference_rates: reference_rates)
      end
      review.answers["historical_fx"] = report.historical_fx if report.historical_fx
      @needs_confirmation = !preview && !save_evidence && report.revision.present? && report.revision != reviewed_revision
      if save_evidence && report.evidence_saveable?
        review.update!(snapshot: report.snapshot.merge("draft" => true, "total" => nil))
      elsif report.complete? && !preview && !save_evidence && !needs_confirmation
        review.update!(snapshot: report.snapshot)
      end
    end
  end

  private
    def resolve_metal_quote
      @metal_quote = ZakatReview::MetalQuote.verify(metal_quote_token, market: @market, currency: @currency, date: @date)
      return unless metal_quote_token.blank? && @answers["gold_price"].blank?

      @metal_quote = ZakatReview::MetalQuote.current(market: @market, currency: @currency, date: @date, fallback: false).quote
      @metal_quote_token = ZakatReview::MetalQuote.sign(metal_quote) if metal_quote
    end

    def indicative_reference_rates
      reference = ZakatReview::MetalQuote.international(currency: @currency, date: @date)
      @previous_quotes = ZakatReview::MetalQuote.previous(market: ZakatReview::MetalQuote::INTERNATIONAL,
        date: @date, currency: @currency, metals: ZakatReview::MetalQuote.missing_metals(reference))
      return unless reference&.dig("records", "gold")

      @indicative_quote = reference
      ZakatReview::MetalQuote.international_history(currency: @currency, date: @date)
    end
end
