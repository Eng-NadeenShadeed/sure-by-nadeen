class ZakatReview::AccountAnswer < ApplicationRecord
  self.table_name = "zakat_review_account_answers"

  belongs_to :review, class_name: "ZakatReview", foreign_key: :zakat_review_id, inverse_of: :account_answers
end
