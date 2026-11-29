# «Modo colchón» of Comercialización's Resumen (Fernando, 2026-11-29): each
# user chooses to see its totals without decimals and what was cut, summed.
class AddSalesCushionToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :sales_cushion, :boolean, default: false, null: false
  end
end
