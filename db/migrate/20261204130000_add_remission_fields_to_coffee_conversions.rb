# The remission of a process (Fernando, 2026-12-04): the sacks that go in
# (typed when sending it), and who takes it and in what vehicle, optional
# (some are processed here, some at third parties).
class AddRemissionFieldsToCoffeeConversions < ActiveRecord::Migration[8.1]
  def change
    add_column :coffee_conversions, :input_sacks, :integer
    add_reference :coffee_conversions, :driver, foreign_key: { to_table: :staff_members }
    add_column :coffee_conversions, :driver_name, :string
    add_reference :coffee_conversions, :vehicle, foreign_key: true
  end
end
