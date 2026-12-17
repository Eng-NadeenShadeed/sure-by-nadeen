class ZakatReviewsController < ApplicationController
  before_action :no_store
  before_action :require_preview_features!
  before_action :require_non_guest!, only: :create
  before_action :load_review, only: %i[show]
  before_action :load_accounts, only: %i[new create asset_choices]
  helper_method :dated_assets

  def index
    @reviews = ZakatReview.where(user: Current.user).order(created_at: :desc).limit(50)
    accessible_account_ids = Current.user.accessible_accounts.historical.ids.to_set
    @visible_estimate_ids = @reviews.filter_map do |review|
      review.id if !review.draft? && review.account_ids.all? { |id| accessible_account_ids.include?(id) }
    end.to_set
  end

  def new
    @date = Date.current
    @answers = {}
    owner_reviews = ZakatReview.where(user: Current.user)
    prior = if params[:from].present?
      owner_reviews.find(params[:from]).tap { |review| review.authorized_accounts(Current.user) }
    else
      owner_reviews.with_expanded_coverage.order(created_at: :desc).first
    end
    copied_market = prior.answers["market"] if params[:from].present? && prior&.local_pricing?
    @market = valid_market(params[:market].presence || copied_market || Current.family.country)
    reuse_evidence(prior, same_date: params[:from].present?) if prior
  end

  def metal_quotes
    @date = Date.iso8601(params[:date].presence&.to_s || Date.current.iso8601)
    return head :bad_request if @date.future?

    @market = valid_market(params[:market])
    currency = Current.family.currency
    if @market.present?
      @local = ZakatReview::MetalQuote.current(market: @market, date: @date, currency: currency)
      @quote = @local.quote
    end
    if @quote&.dig("records", "gold").nil?
      @indicative = ZakatReview::MetalQuote.international(currency: currency, date: @date)
      @previous_quotes = ZakatReview::MetalQuote.previous(market: ZakatReview::MetalQuote::INTERNATIONAL,
        date: @date, currency: currency, metals: ZakatReview::MetalQuote.missing_metals(@indicative))
    end
    render layout: false
  rescue Date::Error
    head :bad_request
  end

  def asset_choices
    @date = Date.iso8601(params[:date].to_s)
    return head :bad_request if @date.future?

    render partial: "zakat_reviews/asset_choices", locals: { selections: {} }
  rescue Date::Error
    head :bad_request
  end

  def create
    @date = Date.iso8601(params.require(:assessment_date).to_s)
    @answers = review_answers
    @answers["accounts"] = account_answers
    raise Date::Error if @date.future?

    @market = valid_market(@answers["market"])
    preview = params[:preview] == "1"
    submission = ZakatReview::Submission.new(user: Current.user, date: @date, currency: Current.family.currency,
      market: @market, answers: @answers, metal_quote_token: params.dig(:review, :metal_quote))
    submission.submit(preview: preview, save_evidence: params[:save_evidence] == "1", reviewed_revision: params[:reviewed_revision])
    @report, @needs_confirmation = submission.report, submission.needs_confirmation
    @metal_quote, @metal_quote_token = submission.metal_quote, submission.metal_quote_token
    @indicative_quote, @indicative_report = submission.indicative_quote, submission.indicative_report
    @previous_quotes = submission.previous_quotes

    if submission.review.persisted?
      redirect_to zakat_review_path(submission.review, locale: locale_from_param), status: :see_other
    elsif preview
      respond_to do |format|
        format.turbo_stream { render turbo_stream: turbo_stream.replace("zakat-review-form", partial: "zakat_reviews/form") }
        format.html { render :new }
      end
    else
      render :new, formats: :html, status: :unprocessable_entity
    end
  rescue Date::Error, ActionController::ParameterMissing
    @answers ||= {}
    @date = Date.current if @date.nil? || @date.future?
    @market ||= valid_market(@answers["market"])
    flash.now[:alert] = t("zakat.issues.date")
    render :new, formats: :html, status: :unprocessable_entity
  end

  def show
    @draft = @review.draft?
    @report = @review.current_report(Current.user)
    @changed = @review.changed_report?(@report)
  end

  private
    def review_answers
      fields = params.require(:review)
      raise ActionController::ParameterMissing, :review unless fields.is_a?(ActionController::Parameters)

      answers = fields.permit(:market, :gold_price, :quote_source, :silver_price, :quote_market, :quote_date, :quote_currency,
        :quote_unit, :gold_purity, :silver_purity, :quote_confirmed, :quote_normalized, :historical_market, :historical_currency,
        :historical_local_confirmed, :confirmed, :historical_prices, :historical_assets,
        :historical_ceiling, :historical_start, :historical_end, :historical_source, :fifo_confirmed, :calendar_confirmed,
        :cash_pool_complete, metal_lots: ZakatReview::MetalLots::FIELDS).to_h
      answers["metal_lots"] = answers["metal_lots"].values if answers["metal_lots"].is_a?(Hash)
      answers
    end

    def account_answers
      selections = params[:accounts] || ActionController::Parameters.new
      raise ActionController::ParameterMissing, :accounts unless selections.is_a?(ActionController::Parameters)

      selections.each_pair.filter_map do |id, fields|
        next unless fields.is_a?(ActionController::Parameters) && fields[:kind].present?

        input = fields.permit(:kind, :share, :opening_lots, :acquisition_dates, :spending_sources, :income_treatments,
          :ownership_changed, :cash_available, :acquired_on, :acquisition_method, :value_confirmed, :trade_intent,
          :collectible, :capital_origin, :capital_on, :capital_evidence, :funding_entry, :sale_entry,
          :capital_confirmed, :holdings_treatment).to_h.compact_blank
        [ id, input ]
      end.to_h
    end

    def dated_assets
      @dated_assets ||= ZakatReview::DatedAssets.new(accounts: @accounts, date: @date).rows
    end

    def valid_market(market)
      ZakatReview::MetalQuote.valid_market?(market) ? market : ""
    end

    def load_review
      @review = ZakatReview.where(user: Current.user).find(params[:id])
    end

    def load_accounts
      @accounts = Current.user.accessible_accounts.historical.alphabetically.includes(:accountable).to_a
    end

    def reuse_evidence(prior, same_date:)
      excluded = %w[confirmed fifo_confirmed calendar_confirmed cash_pool_complete metal_quote historical_fx quote_issue
        gold_grams gold_recent silver_grams silver_recent gold_price silver_price]
      same_pricing = same_date && prior.currency == Current.family.currency && prior.answers["market"] == @market
      unless same_pricing
        excluded += %w[quote_market quote_date quote_currency quote_unit gold_purity silver_purity quote_confirmed quote_normalized
          quote_source historical_market historical_currency historical_prices historical_assets historical_ceiling historical_start
          historical_end historical_source historical_local_confirmed]
      end
      excluded += %w[historical_prices historical_ceiling quote_confirmed quote_market quote_date] unless prior.recorded_pricing?
      @answers = prior.answers.except(*excluded).deep_dup
      if same_pricing && prior.recorded_pricing?
        prior.answers.dig("metal_quote", "records")&.each do |metal, record|
          @answers["#{metal}_price"] = record["amount"] if record["type"] == "manual"
        end
      end
      @legacy_metals = prior.answers.values_at("gold_grams", "silver_grams").any? { |weight| weight.to_d.positive? }
      accessible = @accounts.map(&:id).to_set
      @answers.fetch("accounts", {}).keep_if { |id, _| accessible.include?(id) }.each_value do |input|
        input.delete("cash_available")
        input.delete("value_confirmed") unless same_date
      end
      Array(@answers["metal_lots"]).reject! { |lot| lot["account_id"].present? && !accessible.include?(lot["account_id"]) }
      @date = prior.assessment_date if same_date
    end
end
