module Finance
  # «Utilidad» adds up the whole business, coffee and loans included: with
  # only what one user registered its figure would be wrong. Administrators
  # only, like the audit log; not a submodule of the permission screens.
  class ProfitPolicy < ApplicationPolicy
    self.module_key = "finance"

    def show? = admin?
    def create? = false
    def update? = false
    def destroy? = false
  end
end
