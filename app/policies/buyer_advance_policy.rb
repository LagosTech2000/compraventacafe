# Advances of a buyer: registering one takes editing in Comercialización,
# like a collection. Only the main user edits one (Fernando, 2026-11-30);
# removed only while not taken off a sale.
class BuyerAdvancePolicy < ApplicationPolicy
  self.module_key = "sales"
  self.submodule_key = "buyers"

  def create? = can?(:update)
  def update? = unlocked? && can?(:update)

  def destroy?
    super && (!record.is_a?(BuyerAdvance) || record.removable?)
  end
end
