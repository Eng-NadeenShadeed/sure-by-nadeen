class ZakatReview::MetalLotAnswer < ApplicationRecord
  self.table_name = "zakat_review_metal_lot_answers"

  belongs_to :review, class_name: "ZakatReview", foreign_key: :zakat_review_id, inverse_of: :metal_lot_answers
end
