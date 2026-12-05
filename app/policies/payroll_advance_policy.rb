# Advances of the farms' payrolls: given by who may register in Planillas
# (plan maestro 2.1), removed only while not taken off a payment, never
# edited.
class PayrollAdvancePolicy < ApplicationPolicy
  self.module_key = "farms"
  self.submodule_key = "payrolls"

  def update?
    false
  end

  def destroy?
    super && record.is_a?(PayrollAdvance) && !record.taken_off?
  end
end
