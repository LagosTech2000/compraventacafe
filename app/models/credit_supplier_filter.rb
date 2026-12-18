# Credit suppliers (Comercialización → Insumos → Proveedores de crédito).
class CreditSupplierFilter < ListFilter
  STATUSES = %w[active inactive].freeze
  ENTRIES = "(SELECT COUNT(*) FROM supply_entries WHERE supply_entries.credit_supplier_id = credit_suppliers.id)".freeze

  field :q, :text
  field :status, :choice, in: STATUSES, default: "active"

  sorts name: text("credit_suppliers.name"), interest: "credit_suppliers.interest_rate", entries: ENTRIES

  def apply(scope)
    scope = scope.where("credit_suppliers.name ILIKE ?", like(q)) if q
    scope = scope.where(active: status == "active") if status
    scope.select("credit_suppliers.*", "#{ENTRIES} AS entries_count").order(:name)
  end
end
