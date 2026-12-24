# The retention receipts go with the producer's page. Never edited; voided
# only by administrators, like an invoice.
class RetentionReceiptPolicy < ApplicationPolicy
  self.module_key = "trading"
  self.submodule_key = "producers"

  def update? = false
  def destroy? = false
  def void? = admin? && !record.voided?
end
