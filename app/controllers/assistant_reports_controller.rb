# «Enviar reporte al desarrollador» from the assistant's panel (Fernando,
# 2026-12-02): the open conversation and the user's note go to the
# Centro de control; the AI writes the summary apart (AssistantReportJob).
class AssistantReportsController < ApplicationController
  rate_limit_per_user name: "assistant_report", to: 5, within: 10.minutes, only: :create

  def create
    authorize :assistant, :create?
    conversation = AssistantConversation.current_for(Current.user)
    knowledge = Assistant::Knowledge.new(Current.user)
    screen = params[:screen].to_s.presence_in(knowledge.guides.keys)

    @report = AssistantReport.new(user: Current.user, note: params.dig(:report, :note).to_s.strip.presence,
                                  transcript: conversation.transcript, screen_key: screen,
                                  screen_title: screen && knowledge.guides[screen][:title],
                                  user_agent: request.user_agent.to_s.first(500), app_version: Assistant.app_version,
                                  status: Assistant.configured? && !Assistant.cap_reached? ? "writing" : "new")
    if @report.save
      AssistantReportJob.perform_later(@report) if @report.status == "writing"
      @report.reload
    else
      render turbo_stream: turbo_stream.update("assistant-alert", t("assistant.alerts.report_blank")), status: :unprocessable_content
    end
  end
end
