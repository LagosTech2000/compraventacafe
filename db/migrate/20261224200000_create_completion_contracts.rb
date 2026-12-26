# The project's completion contract (Fernando, 2026-12-24), written, signed
# and kept only here: signed on screen by the client, then, once paid, by
# the developer. A voided one stays; only one is not voided.
class CreateCompletionContracts < ActiveRecord::Migration[8.1]
  def change
    create_table :completion_contracts do |t|
      t.string :title, null: false
      t.text :body, null: false
      t.decimal :amount, precision: 12, scale: 2, null: false
      t.text :payment_instructions
      t.references :signer, null: false, foreign_key: { to_table: :users }
      t.boolean :active, null: false, default: false
      t.datetime :activated_at

      t.string :client_name
      t.string :client_dni
      t.datetime :accepted_at
      t.datetime :client_signed_at
      t.jsonb :client_signature
      t.string :client_ip
      t.string :client_device
      t.string :client_seal

      t.date :paid_on
      t.string :payment_method
      t.string :payment_reference

      t.string :developer_name
      t.string :developer_dni
      t.datetime :developer_signed_at
      t.jsonb :developer_signature
      t.string :developer_ip
      t.string :developer_device
      t.string :final_seal

      t.datetime :voided_at
      t.string :void_reason
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :completion_contracts, "(voided_at IS NULL)", unique: true, where: "voided_at IS NULL",
              name: "index_completion_contracts_on_current"
  end
end
