require "test_helper"

class Zakat::RefreshJobTest < ActiveJob::TestCase
  setup do
    @user = users(:family_admin)
    @account = accounts(:depository)
  end

  test "fans out once per user with saved estimates and coalesces pending requests" do
    create_review
    create_review
    create_review(user: users(:family_member), draft: true)

    assert_enqueued_jobs 1, only: Zakat::RefreshJob do
      Zakat::RefreshJob.perform_now
      Zakat::RefreshJob.perform_now
    end
    perform_enqueued_jobs(only: Zakat::RefreshJob)
    assert_enqueued_jobs 1, only: Zakat::RefreshJob do
      Zakat::RefreshJob.enqueue_for(@user)
    end
  ensure
    perform_enqueued_jobs(only: Zakat::RefreshJob)
  end

  test "does no work for a user without saved estimates" do
    draft = create_review(draft: true)

    assert_no_enqueued_jobs { Zakat::RefreshJob.perform_now(@user) }

    assert_nil draft.reload.last_checked_at
  end

  test "skips an inaccessible review and continues to a later eligible review" do
    member = users(:family_member)
    inaccessible = create_review(user: member)
    eligible = create_review(user: member, account: nil)
    account_shares(:depository_shared_with_member).destroy!

    Zakat::RefreshJob.perform_now(member)

    assert_nil inaccessible.reload.last_checked_at
    assert eligible.reload.last_checked_at
  end

  test "isolates errors without recording the exception message" do
    invalid_review = create_review
    invalid_review.update_column(:answers, { "accounts" => "INVALID-PRIVATE-DATA" })
    eligible = create_review(account: nil)

    assert_difference -> { DebugLogEntry.where(category: "zakat", source: "Zakat::RefreshJob").count }, 1 do
      Zakat::RefreshJob.perform_now(@user)
    end

    refute_includes DebugLogEntry.where(category: "zakat", source: "Zakat::RefreshJob").last.message, "INVALID-PRIVATE-DATA"
    assert_nil invalid_review.reload.last_checked_at
    assert eligible.reload.last_checked_at
  end

  test "repeated checks preserve evidence and flag a known Hawl date once reached" do
    review = create_review(account: nil)
    due_on = Date.current + 1
    result = stub(complete?: true, revision: "saved", next_hawl_due_on: due_on)
    ZakatReview.any_instance.stubs(:current_report).with(@user).returns(result)

    freeze_time do
      Zakat::RefreshJob.perform_now(@user)
      first = review.reload.attributes
      assert_equal "up_to_date", first.fetch("refresh_status")
      assert_equal due_on, first.fetch("next_hawl_due_on")
      Zakat::RefreshJob.perform_now(@user)
      assert_equal first, review.reload.attributes
    end

    travel 1.day do
      Zakat::RefreshJob.perform_now(@user)
      assert_equal "needs_review", review.reload.refresh_status
      assert_equal({ "revision" => "saved" }, review.snapshot)
    end
  end

  private
    def create_review(user: @user, account: @account, draft: false)
      selections = account ? { account.id => { "kind" => "cash", "share" => "100" } } : {}
      snapshot = { "revision" => "saved" }
      snapshot["draft"] = true if draft
      ZakatReview.create!(user: user, assessment_date: Date.current, currency: "USD", method_version: ZakatReview::LEGACY_METHOD,
        answers: { "accounts" => selections, "gold_price" => "100" }, snapshot: snapshot)
    end
end
