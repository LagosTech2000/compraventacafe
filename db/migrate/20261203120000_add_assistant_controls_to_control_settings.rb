# The Asistente de IA's controls of user 1 in the Centro de control
# (Fernando, 2026-12-03): a master switch, the monthly cap and the moment
# its counter was last reset.
class AddAssistantControlsToControlSettings < ActiveRecord::Migration[8.1]
  def change
    add_column :control_settings, :assistant_on, :boolean, default: true, null: false
    add_column :control_settings, :assistant_monthly_cap, :decimal, precision: 10, scale: 2, default: "10.0", null: false
    add_column :control_settings, :assistant_spend_reset_at, :datetime
  end
end
