# Documentos privados (the promissory note and the loan contract): only
# admins see and edit their text (Fernando, 2026-10-22: legal text), and
# create templates (Fernando, 2026-12-26). None is deleted: a template is
# turned off.
class PrivateDocumentPolicy < ApplicationPolicy
  self.module_key = "administration"

  def index? = admin?
  def show? = admin?
  def update? = admin?

  def create? = admin?
  def destroy? = false

  private
    def admin?
      user.present? && user.active? && user.admin?
    end
end
