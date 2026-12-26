# The completion contract, for whoever signs it for the client (Fernando,
# 2026-12-24): only theirs, while it is on or once they signed it. User 1
# works on it from the Centro de control (MaintenancePolicy); nobody else
# reads it, administrators included.
class CompletionContractPolicy < ApplicationPolicy
  def show? = record.present? && user.present? && user.active? && record.signer_id == user.id && (record.active? || record.client_signed?) && !record.voided?
  def update? = show? && !record.client_signed?
  def sign? = update?
  def download? = show? && record.client_signed?
end
