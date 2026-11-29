# The satisfaction survey (Fernando, 2026-11-29): the administrators answer
# it while it is due (SatisfactionResponse.due_for?); the main user sees it
# as a test, from the Centro de control (nothing is saved).
class SatisfactionSurveyPolicy < ApplicationPolicy
  self.module_key = "administration"

  def show? = due? || preview?
  def create? = show?
  def postpone? = due?
  def preview? = admin? && user.data_exporter?

  private
    def due? = SatisfactionResponse.due_for?(user)
end
