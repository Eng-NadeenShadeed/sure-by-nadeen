class ZakatReview < ApplicationRecord
  belongs_to :user

  LEGACY_METHOD = "jo-shafii-1"
  CASH_METHOD = "jo-shafii-2"
  COVERAGE_METHOD = "jo-shafii-3"
  LOCAL_PRICE_METHOD = "jo-shafii-4"
  INTERNATIONAL_PRICE_METHOD = "jo-shafii-5"
  METHOD_CAPABILITIES = {
    LEGACY_METHOD => %i[legacy_calculation],
    CASH_METHOD => [],
    COVERAGE_METHOD => %i[expanded],
    LOCAL_PRICE_METHOD => %i[expanded recorded_pricing local_pricing],
    INTERNATIONAL_PRICE_METHOD => %i[expanded recorded_pricing international_pricing]
  }.transform_values(&:freeze).freeze
  ACCOUNT_TREATMENTS = {
    "Depository" => %w[cash rent].freeze,
    "Investment" => %w[cash].freeze,
    "Property" => %w[home rental trade].freeze
  }.freeze
  ASSET_TREATMENTS = {
    "Depository" => %w[cash rent restricted],
    "Investment" => %w[cash restricted],
    "Property" => %w[home rental trade disposed specialized],
    "Vehicle" => %w[personal operational rental trade disposed],
    "OtherAsset" => %w[personal operational rental trade disposed metal receivable specialized],
    "Crypto" => %w[specialized],
    "CreditCard" => %w[debt receivable],
    "Loan" => %w[debt],
    "OtherLiability" => %w[debt]
  }.freeze
  EXPANDED_SOURCES = {
    commerce: "https://aliftaa.jo/QuestionPrint.aspx?QuestionId=3712",
    trade_nisab: "https://aliftaa.jo/research-fatwas/2974",
    profits: "https://www.aliftaa.jo/fatwa/576/",
    shares: "https://www.aliftaa.jo/research-fatwas/663/"
  }.freeze
  SOURCES = {
    cash: "https://aliftaa.jo/fatwa/3092/",
    gold: "https://aliftaa.jo/fatwa/4327/",
    silver: "https://www.aliftaa.jo/photos/3fee077a-9e60-4e3c-8db9-c4e83032b564.pdf#page=49",
    jewelry: "https://aliftaa.jo/fatwa/2280/",
    rental: "https://aliftaa.jo/fatwa/1217/",
    trade: "https://aliftaa.jo/fatwa/2975/",
    debt: "https://aliftaa.jo/fatwa/255/"
  }.freeze

  validates :assessment_date, :currency, :method_version, presence: true
  validate { errors.add(:assessment_date, :invalid) if assessment_date && assessment_date.future? }

  scope :saved_estimates, -> { where("snapshot -> 'draft' IS DISTINCT FROM 'true'::jsonb") }
  scope :with_expanded_coverage, -> { where(method_version: METHOD_CAPABILITIES.select { |_, capabilities| capabilities.include?(:expanded) }.keys) }
  scope :including_account, ->(id) do
    where("answers @> :accounts OR answers @> :metals",
      accounts: { accounts: { id => {} } }.to_json,
      metals: { metal_lots: [ { account_id: id } ] }.to_json)
  end

  def self.consistent_read(&block)
    options = connection.transaction_open? ? {} : { isolation: :repeatable_read }
    transaction(**options, &block)
  end

  def draft?
    snapshot["draft"] == true
  end

  def current_report(viewer)
    self.class.consistent_read { ZakatReview::Report.new(self, viewer, preview: draft?) }
  end

  def changed_report?(report)
    !draft? && (!report.complete? || report.revision != snapshot["revision"])
  end

  def refresh_status!(viewer)
    checked_at = Time.current
    report = current_report(viewer)
    due_on = report.next_hawl_due_on
    status = changed_report?(report) || (due_on && due_on <= Date.current) ? "needs_review" : "up_to_date"

    self.class.saved_estimates.where(id: id)
      .where("last_checked_at IS NULL OR last_checked_at < ?", checked_at)
      .update_all(last_checked_at: checked_at, refresh_status: status, next_hawl_due_on: due_on)
  end

  def expanded?
    supports?(:expanded)
  end

  def local_pricing?
    supports?(:local_pricing)
  end

  def recorded_pricing?
    supports?(:recorded_pricing)
  end

  def international_pricing?
    supports?(:international_pricing)
  end

  def legacy_calculation?
    supports?(:legacy_calculation)
  end

  def account_ids
    ids = answers.fetch("accounts", {}).keys
    ids |= Array(answers["metal_lots"]).filter_map { |lot| lot["account_id"].presence } if expanded?
    ids
  end

  def authorized_accounts(viewer)
    raise ActiveRecord::RecordNotFound unless user_id == viewer.id
    accounts = viewer.accessible_accounts.historical.where(id: account_ids).order(:id).to_a
    raise ActiveRecord::RecordNotFound unless accounts.map(&:id).sort == account_ids.sort
    accounts
  end

  private
    def supports?(capability)
      METHOD_CAPABILITIES[method_version]&.include?(capability) || false
    end
end
