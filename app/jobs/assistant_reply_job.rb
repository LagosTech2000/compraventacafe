# Writes an answer of the Asistente de IA apart from the request (Fernando,
# 2026-12-02: the call must not hold one of Puma's threads). The :async
# adapter runs it in this same process; tests run it inline.
class AssistantReplyJob < ApplicationJob
  # The conversation may end (and be deleted) before the job runs.
  discard_on ActiveJob::DeserializationError

  def perform(message)
    Assistant::Responder.new(message).call if message.open?
  end
end
