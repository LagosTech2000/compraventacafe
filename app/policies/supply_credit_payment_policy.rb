# Payments to the supplier of supplies on credit (Fernando, 2026-12-17): they
# go with Insumos, like the entry. Registered or removed (only the last),
# never edited.
class SupplyCreditPaymentPolicy < ApplicationPolicy
  self.module_key = "sales"
  self.submodule_key = "supplies"

  def update? = false
end
