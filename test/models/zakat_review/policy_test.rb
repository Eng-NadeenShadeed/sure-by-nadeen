require "test_helper"

class ZakatReview::PolicyTest < ActiveSupport::TestCase
  test "all five saved versions use the existing values and source references" do
    versions = %w[jo-shafii-1 jo-shafii-2 jo-shafii-3 jo-shafii-4 jo-shafii-5]

    versions.each do |version|
      policy = ZakatReview.new(method_version: version).policy
      assert_equal "jo-shafii-v1", policy.version
      assert_equal BigDecimal("0.025"), policy.rate
      assert_equal 85, policy.gold_nisab
      assert_equal 600, policy.silver_nisab
      assert_equal "https://www.aliftaa.jo/photos/3fee077a-9e60-4e3c-8db9-c4e83032b564.pdf#page=49", policy.sources(expanded: false).fetch(:silver)
      assert_equal "https://www.aliftaa.jo/research-fatwas/663/", policy.sources(expanded: true).fetch(:shares)
      assert_not policy.sources(expanded: false).key?(:shares)
    end
  end
end
