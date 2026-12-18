# A purchase can be saved before its price is known (client, 2026-12-18:
# «poner el precio al facturar»). Without a price its total is 0 until one
# is given; an invoice never takes it so.
class AllowPurchasesWithoutPrice < ActiveRecord::Migration[8.1]
  def change
    change_column_null :purchases, :price_per_pound, true
  end
end
