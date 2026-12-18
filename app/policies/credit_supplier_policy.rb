# The credit suppliers (Comercialización → Insumos, client 2026-12-18), with
# the supplies' permission: deactivated, never deleted.
class CreditSupplierPolicy < ApplicationPolicy
  self.module_key = "sales"
  self.submodule_key = "supplies"

  def destroy? = false
end
