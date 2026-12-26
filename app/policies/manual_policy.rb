# The manual is open to every signed-in user; it only has what each one can
# open (Manual).
class ManualPolicy < ApplicationPolicy
  def show? = user.present? && user.active?
end
