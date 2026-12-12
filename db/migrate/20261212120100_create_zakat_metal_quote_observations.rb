class CreateZakatMetalQuoteObservations < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_metal_quote_observations, id: :uuid do |t|
      t.string :market, null: false
      t.string :basis, null: false
      t.string :metal, null: false
      t.date :quoted_on, null: false
      t.datetime :quoted_at, null: false
      t.jsonb :payload, null: false

      t.index %i[market basis metal quoted_on], unique: true, name: "index_zakat_metal_quote_observations_by_day"
    end
  end
end
