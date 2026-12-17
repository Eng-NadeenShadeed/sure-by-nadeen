class ZakatReview::AnswerStorage
  def initialize(review)
    @review = review
  end

  def persist
    # The original answer document remains the input for historical revisions.
    # The relational rows can be replaced atomically when the answer document is saved.
    if @review.structured_answers?
      @review.account_answers.delete_all(:delete_all)
      @review.metal_lot_answers.delete_all(:delete_all)
    end

    answers = @review.answers.deep_stringify_keys if @review.answers.is_a?(Hash)
    accounts = answers&.fetch("accounts", {})
    metal_lots = answers && (answers["metal_lots"] || [])
    structured = accounts.is_a?(Hash) && accounts.values.all?(Hash) && metal_lots.is_a?(Array) && metal_lots.all?(Hash)

    if structured
      account_rows = accounts.map { |account_id, input| account_attributes(account_id, input) }
      metal_rows = metal_lots.each_with_index.map { |input, position| metal_attributes(input, position) }
      @review.account_answers.insert_all!(account_rows) if account_rows.any?
      @review.metal_lot_answers.insert_all!(metal_rows) if metal_rows.any?
    end

    if structured != @review.structured_answers?
      @review.update_column(:structured_answers, structured)
    end
  end

  private
    def account_attributes(account_id, input)
      share = input["share"].to_s
      ownership_share = BigDecimal(share) if share.match?(/\A\d{1,16}(?:\.\d{1,8})?\z/)
      { account_id: account_id, kind: input["kind"], ownership_share: ownership_share, evidence: input.except("kind", "share") }
    end

    def metal_attributes(input, position)
      { position: position, account_id: input["account_id"].presence, metal: input["metal"], purpose: input["purpose"],
        evidence: input.except("account_id", "metal", "purpose") }
    end
end
