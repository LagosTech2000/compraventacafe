# A shipment without the local scale takes its weight from its lots
# (Fernando, 2026-11-29: «cuando registra la salida sin báscula local, que
# tome el peso del lote y que pueda colocar los sacos que lleva ese
# camión»): its local gross and net are its lots', its sacks are typed.
class AddOriginFromLotsToShipments < ActiveRecord::Migration[8.1]
  def change
    add_column :shipments, :origin_from_lots, :boolean, default: false, null: false
  end
end
