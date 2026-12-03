module Administration
  # «Reiniciar contador» of the Asistente de IA's monthly cap (Centro de
  # control, only User::DATA_EXPORTER_ID; Fernando, 2026-12-03): the cap
  # counts from now on. What was spent stays recorded in AssistantUsage.
  class AssistantSpendResetsController < ApplicationController
    def create
      authorize :maintenance, :index?
      ControlSetting.current.update!(assistant_spend_reset_at: Time.current)
      redirect_to administration_assistant_reports_path, notice: t(".success")
    end
  end
end
