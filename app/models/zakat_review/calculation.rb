class ZakatReview::Calculation
  POOLED = %w[cash rent gold trade].freeze
  SECTIONS = (POOLED + %w[silver home rental]).freeze

  attr_reader :amounts, :due, :gold_threshold, :pool, :silver_weight

  # The caller verifies ownership, coverage and hawl before displaying a total.
  # Each pair holds the owned value and the part with a completed hawl.
  def initialize(values:, gold_price:, silver_weight:, policy: ZakatReview::Policy.current)
    @gold_threshold = gold_price * policy.gold_nisab
    @silver_weight = silver_weight
    @amounts = values
    @pool = POOLED.sum { |section| values.fetch(section).first }
    @due = SECTIONS.to_h do |section|
      qualified = section == "silver" ? silver_weight >= policy.silver_nisab : pool >= gold_threshold
      [ section, qualified ? values.fetch(section).last * policy.rate : 0 ]
    end
  end

  def total
    due.values.sum
  end
end
