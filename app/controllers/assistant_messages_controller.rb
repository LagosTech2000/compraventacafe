# A question to the Asistente de IA. It answers apart (AssistantReplyJob),
# streaming over AssistantChannel, so the request returns at once with the
# question and an empty answer the panel fills.
class AssistantMessagesController < ApplicationController
  rate_limit_per_user name: "assistant", to: 10, within: 1.minute, only: :create

  def create
    authorize :assistant, :create?
    @conversation = AssistantConversation.current_for(Current.user)
    return refuse(:not_configured) unless Assistant.configured?
    return refuse(:cap_reached) if Assistant.cap_reached?
    return refuse(:busy_answering) if @conversation.busy?

    question = @conversation.messages.new(role: "user", content: params.expect(message: [ :content ])[:content].to_s.strip,
                                          screen_key: screen_key)
    return refuse(:blank) unless question.valid?

    @answer = AssistantConversation.transaction do
      question.save!
      @conversation.update!(last_message_at: Time.current)
      @conversation.messages.create!(role: "assistant", status: "pending")
    end
    @question = question
    AssistantReplyJob.perform_later(@answer)
    # A quick answer (or failure) may be finished already: the panel shows it as it is.
    @answer.reload
  end

  private
    # Only a key the guides know (Assistant::Knowledge).
    def screen_key
      key = params[:screen].to_s
      key if Assistant::Knowledge.new(Current.user).exists?(key)
    end

    def refuse(reason)
      render turbo_stream: turbo_stream.update("assistant-alert", t("assistant.alerts.#{reason}")), status: :unprocessable_content
    end
end
