# The panel of the Asistente de IA (Fernando, 2026-12-02; Assistant): the
# open conversation, the model it uses and ending it. Its text lives only
# while it is open: ending it deletes it.
class AssistantsController < ApplicationController
  before_action :set_conversation

  def show
  end

  # Haiku by default; Sonnet only after the cost warning, for this
  # conversation (the panel asks before sending).
  def update
    @conversation.update!(model_key: params.expect(:model_key))
    render turbo_stream: turbo_stream.replace("assistant-model", partial: "assistants/model", locals: { conversation: @conversation })
  end

  # «Terminar conversación»: its text is deleted; a new one starts on Haiku.
  def destroy
    @conversation.destroy!
    @conversation = AssistantConversation.current_for(Current.user)
    render turbo_stream: turbo_stream.replace("assistant-body", template: "assistants/show")
  end

  private
    def set_conversation
      authorize :assistant, :"#{action_name}?"
      @conversation = AssistantConversation.current_for(Current.user)
    end
end
