# Paying a loan with the producer's invoices still to pay (client,
# 2026-12-21): like the pago con café from a purchase
# (PurchaseLoanSettlementPolicy), it takes creating in loans and seeing
# the purchases, a loan still owed and a purchase whose money is left.
class LoanInvoiceSettlementPolicy < ApplicationPolicy
  self.module_key = "loans"
  self.submodule_key = "loans"

  def create?
    super && user.can?("trading.purchases", :read) && !record.loan.paid_off? && record.purchases.any?
  end
end
