# Advances in the farms' payrolls (plan maestro 2.1, Fernando 2026-12-04):
# money that leaves an account on its day and is taken off in full from the
# payment of the period that holds that day, as in the Planilla interna.
class CreatePayrollAdvances < ActiveRecord::Migration[8.1]
  def change
    create_table :payroll_advances do |t|
      t.references :payroll, null: false, foreign_key: true
      t.references :payroll_member, null: false, foreign_key: true
      t.date :given_on, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.string :payment_method, null: false
      t.references :money_account, null: false, foreign_key: true
      t.text :observations
      t.references :payroll_payment, foreign_key: true
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end
    add_index :payroll_advances, :given_on

    add_column :payroll_payment_lines, :advances_amount, :decimal, precision: 14, scale: 2, default: 0, null: false
    add_column :payroll_payments, :advances_total, :decimal, precision: 14, scale: 2, default: 0, null: false
  end
end
