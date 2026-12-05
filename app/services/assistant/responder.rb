module Assistant
  # Writes one answer of the assistant (AssistantReplyJob): builds the
  # request from the conversation and the guides, streams the text to the
  # user's panel (AssistantChannel) as it arrives, answers the model's
  # read_guide calls, checks the answer for code (CodeGuard) and records
  # what it cost (AssistantUsage).
  class Responder
    MAX_TOKENS = 1_500
    # read_guide rounds before the answer must come.
    MAX_ROUNDS = 4
    # Seconds between two pieces of text sent to the panel.
    FLUSH_EVERY = 0.08

    READ_GUIDE = {
      name: "read_guide",
      description: "Returns the whole help guide of a screen or process of the system, by its key from the index " \
                   "(for example screens.trading.purchases.index or processes.purchase_lifecycle). Use it when the " \
                   "question is about a screen other than the current one. Read several if the answer needs them.",
      input_schema: {
        type: "object",
        properties: { key: { type: "string", description: "The guide's key, exactly as in the index." } },
        required: [ "key" ]
      }
    }.freeze

    def initialize(message)
      @message = message
      @conversation = message.conversation
      @user = @conversation.user
      @model = @conversation.model
      @knowledge = Knowledge.new(@user)
    end

    def call
      @message.update!(status: "streaming")
      text = +""
      messages = history

      answer_from = 0
      MAX_ROUNDS.times do |round|
        # What the model wrote before a read_guide call («I need to check…»)
        # is not the answer: only the last round's text is kept.
        answer_from = text.length
        response = stream_round(messages, text, last: round == MAX_ROUNDS - 1)
        tool_uses = response.content.select { it.type == :tool_use }
        break if tool_uses.empty? || response.stop_reason != :tool_use

        messages << { role: "assistant", content: response.content.filter_map { block_param(it) } }
        messages << { role: "user", content: tool_uses.map { tool_result(it) } }
      end

      finish(text[answer_from..].to_s.strip.presence || refusal(:no_information))
    rescue Anthropic::Errors::APIStatusError => error
      fail_with(error_key(error.type))
    rescue Anthropic::Errors::APIConnectionError
      fail_with(:connection)
    end

    private
      # One request, streamed. Text goes to the panel unless the answer
      # turned out to carry code; then the rest is read but not shown.
      def stream_round(messages, text, last:)
        stream = Assistant.client.messages.stream(**request(messages, tools: !last))
        # What came before a read_guide call stays apart from what follows.
        pending = text.present? && !text.end_with?("\n") ? +"\n\n" : +""
        text << pending
        flushed_at = monotonic

        stream.each do |event|
          next unless event.type == :content_block_delta && event.delta.type == :text_delta
          next if @blocked

          text << event.delta.text
          pending << event.delta.text
          if CodeGuard.code?(text)
            @blocked = true
            next
          end
          next if monotonic - flushed_at < FLUSH_EVERY

          broadcast(type: "delta", id: @message.id, text: pending)
          pending = +""
          flushed_at = monotonic
        end
        broadcast(type: "delta", id: @message.id, text: pending) if pending.present? && !@blocked

        response = stream.accumulated_message
        AssistantUsage.record!(user: @user, model: @model, purpose: "answer", usage: response.usage)
        @refused = true if response.stop_reason == :refusal
        response
      end

      def request(messages, tools:)
        params = {
          model: @model.id,
          max_tokens: MAX_TOKENS,
          system_: [ { type: "text", text: Prompt.system(@knowledge), cache_control: { type: "ephemeral" } } ],
          messages:,
          output_config: { effort: :low },
          cache_control: { type: "ephemeral" }
        }
        # Haiku answers without thinking (a help chat); Sonnet cannot turn it off.
        params[:thinking] = { type: "disabled" } unless @conversation.sonnet?
        params[:tools] = [ READ_GUIDE ] if tools
        params
      end

      # The conversation so far: the questions (each with the guide of the
      # screen it was asked on) and the answers that came.
      def history
        turns = @conversation.messages.where(status: "done").where.not(id: @message.id).map do |message|
          content = message.user? ? Prompt.question(message, @knowledge) : message.content
          { role: message.role, content: [ { type: "text", text: content } ] }
        end
        # Two questions in a row (an answer failed) go as one turn.
        turns.chunk_while { |a, b| a[:role] == b[:role] }.map do |group|
          { role: group.first[:role], content: group.flat_map { it[:content] } }
        end
      end

      def block_param(block)
        case block.type
        when :text then { type: "text", text: block.text }
        when :tool_use then { type: "tool_use", id: block.id, name: block.name, input: block.input.to_h }
        when :thinking then { type: "thinking", thinking: block.thinking, signature: block.signature }
        when :redacted_thinking then { type: "redacted_thinking", data: block.data }
        end
      end

      def tool_result(tool_use)
        key = tool_use.input.to_h.transform_keys(&:to_s)["key"].to_s
        guide = @knowledge.guide(key)
        { type: "tool_result", tool_use_id: tool_use.id, content: guide || "No hay una guía con esa clave. Usa una clave del índice.",
          is_error: guide.nil? }
      end

      def finish(text)
        text = refusal(:not_designed) if @blocked || @refused
        @message.update!(content: text, status: "done")
        @conversation.update!(last_message_at: Time.current)
        broadcast_done
      end

      def fail_with(key)
        @message.update!(content: I18n.t("assistant.errors.#{key}"), status: "failed")
        broadcast_done
      end

      def broadcast_done
        html = ApplicationController.render(partial: "assistant/message", locals: { message: @message })
        broadcast(type: "done", id: @message.id, html:, spent: Usage.tooltip)
      end

      def broadcast(payload) = AssistantChannel.broadcast_to(@user, payload)

      def refusal(key) = I18n.t("assistant.refusals.#{key}")

      def error_key(type)
        case type
        when :billing_error then :no_credits
        when :authentication_error, :permission_error then :bad_key
        when :rate_limit_error, :overloaded_error then :busy
        else :failed
        end
      end

      def monotonic = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
