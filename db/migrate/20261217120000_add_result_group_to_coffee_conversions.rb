# One result for several processes of the same kind and place (client,
# 2026-12-17: several processes fill one dryer): the processes whose result
# was registered together share this key.
class AddResultGroupToCoffeeConversions < ActiveRecord::Migration[8.1]
  def change
    add_column :coffee_conversions, :result_group, :string
    add_index :coffee_conversions, :result_group
  end
end
