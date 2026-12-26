module Administration
  # The switch that pauses the system, what its page says and what the
  # client is reminded of (Centro de control, only the main user; Fernando,
  # 2026-12-26). Audited.
  class SystemPausesController < ApplicationController
    before_action { authorize :maintenance, :create? }

    # What it says, without turning it on or off.
    def update
      finish ControlSetting.current.update(params.expect(control_setting: %i[pause_message first_used_on survey_answered_for]))
    end

    def create = finish(ControlSetting.current.update(paused_at: Time.current))
    def destroy = finish(ControlSetting.current.update(paused_at: nil))

    private
      def finish(saved)
        message = saved ? { notice: t(".success") } : { alert: ControlSetting.current.errors.full_messages.to_sentence.presence || t("errors.handled.bad_request") }
        redirect_to administration_completion_contract_path, **message, status: :see_other
      end
  end
end
