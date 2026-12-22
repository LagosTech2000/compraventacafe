# The carrier's trip price is paid from an account (client, 2026-12-21:
# «caja principal», the one suggested for cash, changeable), on the day the
# shipment leaves. The ones from before keep no account: no money moved.
class AddTripPaymentToShipments < ActiveRecord::Migration[8.1]
  def change
    add_reference :shipments, :trip_money_account, foreign_key: { to_table: :money_accounts }
    add_column :shipments, :trip_payment_method, :string
    add_column :shipments, :trip_paid_on, :date
  end
end
