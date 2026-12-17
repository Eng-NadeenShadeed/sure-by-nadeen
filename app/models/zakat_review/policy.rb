require "yaml"
require "bigdecimal"

class ZakatReview::Policy
  BASE_VERSION = "jo-shafii-v1"
  CONFIG = YAML.safe_load_file(Rails.root.join("config/zakat/policies.yml"), freeze: true)

  attr_reader :version, :rate, :gold_nisab, :silver_nisab

  def initialize(version, data)
    @version = version
    rules = data.fetch("rules")
    @rate = BigDecimal(rules.fetch("rate").fetch("value"))
    @gold_nisab = rules.fetch("gold_nisab").fetch("grams")
    @silver_nisab = rules.fetch("silver_nisab").fetch("grams")
    @sources = data.fetch("sources").symbolize_keys.freeze
    @expanded_sources = @sources.merge(data.fetch("expanded_sources").symbolize_keys).freeze
    freeze
  end

  POLICIES = CONFIG.fetch("policies").to_h { |version, data| [ version, new(version, data) ] }.freeze

  def self.for_method(method_version)
    version = CONFIG.fetch("method_versions").fetch(method_version, BASE_VERSION)
    POLICIES.fetch(version)
  end

  def self.current
    for_method(ZakatReview::LOCAL_PRICE_METHOD)
  end

  def sources(expanded:)
    expanded ? @expanded_sources : @sources
  end
end
