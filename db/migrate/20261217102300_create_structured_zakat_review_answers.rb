class CreateStructuredZakatReviewAnswers < ActiveRecord::Migration[8.1]
  def change
    add_column :zakat_reviews, :structured_answers, :boolean, default: false, null: false

    create_table :zakat_review_account_answers, id: :uuid do |t|
      t.references :zakat_review, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.string :account_id, null: false
      t.string :kind
      t.decimal :ownership_share
      t.jsonb :evidence, default: {}, null: false

      t.index %i[zakat_review_id account_id], unique: true, name: "index_zakat_account_answers_on_review_and_account"
      t.index %i[account_id zakat_review_id], name: "index_zakat_account_answers_on_account_and_review"
    end

    create_table :zakat_review_metal_lot_answers, id: :uuid do |t|
      t.references :zakat_review, type: :uuid, null: false, index: false, foreign_key: { on_delete: :cascade }
      t.integer :position, null: false
      t.string :account_id
      t.string :metal
      t.string :purpose
      t.jsonb :evidence, default: {}, null: false

      t.index %i[zakat_review_id position], unique: true, name: "index_zakat_metal_answers_on_review_and_position"
      t.index %i[account_id zakat_review_id], where: "account_id IS NOT NULL", name: "index_zakat_metal_answers_on_account_and_review"
    end
  end
end
