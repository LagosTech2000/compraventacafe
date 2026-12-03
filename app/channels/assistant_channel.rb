# The answers of the Asistente de IA, as they are written, to the user who
# asked (Assistant::Responder). Each user hears only their own stream, and
# only while the assistant is open to them (AssistantPolicy).
class AssistantChannel < ApplicationCable::Channel
  def subscribed
    return reject unless current_user && AssistantPolicy.new(current_user, :assistant).show?

    stream_for current_user
  end
end
