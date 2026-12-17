require "test_helper"

class ZakatReview::AnswerStorageTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @account = accounts(:depository)
    @linked_account = accounts(:investment)
  end

  test "stores queryable account and ordered metal answers while retaining the original documents" do
    answers = {
      "accounts" => { @account.id => { "kind" => "cash", "share" => "50.25", "opening_lots" => "2024-01-01, 900" } },
      "metal_lots" => [
        { "account_id" => @linked_account.id, "metal" => "gold", "purpose" => "savings", "weight" => "5" },
        { "metal" => "silver", "purpose" => "jewelry", "weight" => "40" }
      ],
      "confirmed" => "1"
    }
    review = ZakatReview.create!(**attributes, answers: answers)

    assert review.reload.structured_answers?
    assert_equal answers, review.answers
    assert_equal attributes.fetch(:snapshot), review.snapshot
    account_answer = review.account_answers.sole
    assert_equal @account.id, account_answer.account_id
    assert_equal "cash", account_answer.kind
    assert_equal BigDecimal("50.25"), account_answer.ownership_share
    assert_equal({ "opening_lots" => "2024-01-01, 900" }, account_answer.evidence)
    assert_equal [ [ 0, "gold", @linked_account.id ], [ 1, "silver", nil ] ],
      review.metal_lot_answers.order(:position).pluck(:position, :metal, :account_id)
    assert_equal [ review.id ], ZakatReview.including_account(@account.id).ids
    assert_equal [ review.id ], ZakatReview.including_account(@linked_account.id).ids
  end

  test "finds existing unstructured answers without changing either saved document" do
    answers = { "accounts" => { @account.id => { "kind" => "rent" } } }
    legacy_id = ZakatReview.insert!(attributes.merge(answers: answers), returning: %w[id]).first.fetch("id")
    legacy = ZakatReview.including_account(@account.id).find(legacy_id)

    refute legacy.structured_answers?
    assert_empty legacy.account_answers
    assert_equal answers, legacy.answers
    assert_equal attributes.fetch(:snapshot), legacy.snapshot
  end

  test "keeps the lookup consistent when the answer document is saved again" do
    answers = { "accounts" => { @account.id => { "kind" => "cash", "share" => "100" } } }
    review = ZakatReview.create!(**attributes, answers: answers)

    review.update!(answers: { "accounts" => { @linked_account.id => { "kind" => "cash", "share" => "50" } } })

    assert_equal [ review.id ], ZakatReview.including_account(@linked_account.id).ids
    assert_empty ZakatReview.including_account(@account.id)
    assert_equal attributes.fetch(:snapshot), review.reload.snapshot
  end

  private
    def attributes
      { user_id: @user.id, currency: "USD", assessment_date: Date.new(2025, 6, 15),
        method_version: ZakatReview::LOCAL_PRICE_METHOD, snapshot: { "total" => "125.0" } }
    end
end
