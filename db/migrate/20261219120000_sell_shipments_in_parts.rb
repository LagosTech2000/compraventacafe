# A shipment sold in parts (Fernando, 2026-12-19): its own buyer's scale is
# the first part; each other part has its buyer and its own scale, and is
# sold apart. What is not sold can go back to a warehouse. Shipments sold
# whole stay the same (their lines have no part).
class SellShipmentsInParts < ActiveRecord::Migration[8.1]
  def change
    change_table :shipments, bulk: true do |t|
      t.boolean :sold_in_parts, default: false, null: false
      t.datetime :parts_finished_at
    end

    create_table :shipment_parts do |t|
      t.references :shipment, null: false, foreign_key: true
      t.references :buyer, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.date :received_on, null: false
      t.string :weight_note_number
      t.decimal :destination_gross_weight, precision: 12, scale: 2, null: false
      t.integer :destination_sacks, null: false
      t.decimal :destination_humidity_percent, precision: 5, scale: 2
      t.decimal :destination_damage_percent, precision: 5, scale: 2
      t.decimal :destination_yield_factor, precision: 6, scale: 4
      t.decimal :destination_tare, precision: 12, scale: 2, null: false
      t.decimal :destination_net_weight, precision: 12, scale: 2, null: false
      t.datetime :voided_at
      t.references :voided_by, foreign_key: { to_table: :users }
      t.integer :lock_version, default: 0, null: false
      t.timestamps
    end

    add_reference :sale_lines, :shipment_part, foreign_key: true
    remove_index :sale_lines, :shipment_id, name: "index_sale_lines_on_active_shipment", unique: true, where: "active"
    add_index :sale_lines, :shipment_id, name: "index_sale_lines_on_active_shipment", unique: true, where: "active AND shipment_part_id IS NULL"
    add_index :sale_lines, :shipment_part_id, name: "index_sale_lines_on_active_part", unique: true, where: "active"

    create_table :shipment_returns do |t|
      t.references :shipment, null: false, foreign_key: true, index: { unique: true }
      t.references :warehouse, null: false, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.datetime :returned_at, null: false
      t.decimal :gross_weight, precision: 12, scale: 2, null: false
      t.integer :sacks, null: false
      t.decimal :humidity_percent, precision: 5, scale: 2
      t.decimal :damage_percent, precision: 5, scale: 2
      t.decimal :yield_factor, precision: 6, scale: 4
      t.decimal :tare, precision: 12, scale: 2, null: false
      t.decimal :net_weight, precision: 12, scale: 2, null: false
      t.timestamps
    end

    add_reference :expenses, :shipment_part, foreign_key: true
    add_reference :shipment_costs, :shipment_part, foreign_key: true
  end
end
