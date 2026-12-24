# The end-of-season retention receipt given to a producer (Fernando,
# 2026-12-24), numbered and kept; and what it prints of the business: its
# IHCAFE code and its operating license, which changes every season
# ({ "2026" => "100-2026/2027" }, by the year the season starts).
class CreateRetentionReceipts < ActiveRecord::Migration[8.1]
  def change
    create_table :retention_receipts do |t|
      t.integer :number, null: false, index: { unique: true }
      t.references :producer, null: false, foreign_key: true
      t.references :farm, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.integer :season_year, null: false
      t.date :issued_on, null: false
      t.decimal :quintals, precision: 12, scale: 2, null: false
      t.decimal :price_per_quintal, precision: 12, scale: 2, null: false
      t.decimal :total, precision: 14, scale: 2, null: false
      t.datetime :voided_at
      t.references :voided_by, foreign_key: { to_table: :users }
      t.string :void_reason
      t.timestamps
    end
    # One per producer and season; a voided one leaves room for another.
    add_index :retention_receipts, %i[producer_id season_year], unique: true, where: "voided_at IS NULL",
              name: "index_retention_receipts_on_active_producer_season"

    add_column :site_settings, :ihcafe_code, :string
    add_column :site_settings, :operating_licenses, :jsonb, default: {}, null: false
  end
end
