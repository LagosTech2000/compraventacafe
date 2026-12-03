module Administration
  # The reports of the Asistente de IA to the developer (Centro de control,
  # only User::DATA_EXPORTER_ID; Fernando, 2026-12-02): new or resolved.
  class AssistantReportsController < ApplicationController
    def index
      authorize :maintenance
      @status = params[:status].presence_in(%w[new resolved]) || "new"
      @reports = AssistantReport.includes(:user).where(status: @status == "new" ? %w[writing new] : "resolved").newest_first
    end

    def update
      authorize :maintenance, :index?
      report = AssistantReport.find(params[:id])
      report.update!(status: params.expect(:status).presence_in(%w[new resolved]) || report.status)
      redirect_to administration_assistant_reports_path(status: report.status == "resolved" ? "new" : "resolved"),
                  notice: t(".#{report.status}")
    end
  end
end
