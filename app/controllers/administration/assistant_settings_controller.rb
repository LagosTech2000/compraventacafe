module Administration
  # The Asistente de IA's master switch and monthly cap (Centro de control,
  # only User::DATA_EXPORTER_ID; Fernando, 2026-12-03). Off, nobody has the
  # assistant; the cap counts both models together.
  class AssistantSettingsController < ApplicationController
    def update
      authorize :maintenance, :index?
      setting = ControlSetting.current
      if setting.update(params.expect(control_setting: %i[assistant_on assistant_monthly_cap]))
        redirect_to administration_assistant_reports_path, notice: t(".success")
      else
        redirect_to administration_assistant_reports_path, alert: setting.errors.full_messages.to_sentence
      end
    end
  end
end
