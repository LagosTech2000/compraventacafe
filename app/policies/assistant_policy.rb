# The Asistente de IA (Fernando, 2026-12-02): only administrators, and only
# while its development quoted apart is on (PaidFeature «ai_assistant»);
# like every development that is off, user 1 still sees it. No permission
# of its own.
class AssistantPolicy < ApplicationPolicy
  self.module_key = "administration"

  def show? = allowed?
  def create? = allowed?
  def update? = allowed?
  def destroy? = allowed?

  # The reports to the developer: user 1, in the Centro de control.
  def reports? = MaintenancePolicy.new(user, :maintenance).index?

  # The key and «Probar conexión», in Configuración del sitio.
  def connection? = user.present? && user.active? && user.admin?

  private
    def allowed? = user.present? && user.active? && user.admin? && (user.data_exporter? || Assistant.enabled?)
end
