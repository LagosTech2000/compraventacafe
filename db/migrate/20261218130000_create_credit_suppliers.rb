# The suppliers that give supplies on credit (client, 2026-12-18: «un
# catálogo específico para ese tipo de créditos… Agrocomercial Gaitán,
# Agrocomercial Santa Fe»), each with the interest it usually charges, if
# known. An entry on credit names one and starts with its interest.
class CreateCreditSuppliers < ActiveRecord::Migration[8.1]
  def up
    create_table :credit_suppliers do |t|
      t.string :name, null: false
      t.string :credit_interest
      t.decimal :interest_rate, precision: 7, scale: 3
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :credit_suppliers, "LOWER(name)", unique: true
    add_reference :supply_entries, :credit_supplier, foreign_key: true

    # The two the client named; their interest is not known yet.
    execute <<~SQL.squish
      INSERT INTO credit_suppliers (name, active, created_at, updated_at)
      VALUES ('Agrocomercial Gaitán', TRUE, NOW(), NOW()), ('Agrocomercial Santa Fe', TRUE, NOW(), NOW())
    SQL
  end

  def down
    remove_reference :supply_entries, :credit_supplier, foreign_key: true
    drop_table :credit_suppliers
  end
end
