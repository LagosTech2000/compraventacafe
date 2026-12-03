# Writes up a report to the developer (Assistant::Reporter), apart from the request.
class AssistantReportJob < ApplicationJob
  # The conversation may end (and be deleted) before the job runs.
  discard_on ActiveJob::DeserializationError

  def perform(report)
    Assistant::Reporter.new(report).call if report.status == "writing"
  end
end
