class AddRefreshStatusToZakatReviews < ActiveRecord::Migration[8.1]
  def change
    change_table :zakat_reviews, bulk: true do |t|
      t.datetime :last_checked_at
      t.string :refresh_status
      t.date :next_hawl_due_on
    end
  end
end
