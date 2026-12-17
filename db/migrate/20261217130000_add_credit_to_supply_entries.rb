# Supplies bought on credit (David, 2026-12-17: «me los dieron al crédito»;
# Fernando: a payable to the supplier, with or without interest, the kind of
# interest chosen in the entry). An entry on credit registers no investment:
# each payment to the supplier does (SupplyCreditPayment).
class AddCreditToSupplyEntries < ActiveRecord::Migration[8.1]
  def change
    change_table :supply_entries, bulk: true do |t|
      t.boolean :on_credit, default: false, null: false
      t.string :credit_interest
      t.decimal :interest_rate, precision: 7, scale: 3
      t.references :finance_category, foreign_key: true
      t.date :paid_off_on
    end
    change_column_null :supply_entries, :expense_id, true

    create_table :supply_credit_payments do |t|
      t.references :supply_entry, null: false, foreign_key: true
      t.date :paid_on, null: false
      t.decimal :amount, precision: 14, scale: 2, null: false
      t.decimal :interest_amount, precision: 14, scale: 2, null: false, default: 0
      t.decimal :principal_amount, precision: 14, scale: 2, null: false, default: 0
      t.string :payment_method, null: false
      t.references :expense, null: false, foreign_key: true, index: { unique: true }
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.text :observations
      t.timestamps
    end
    add_index :supply_credit_payments, :paid_on
  end
end
