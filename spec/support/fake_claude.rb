# The Asistente de IA never calls the Claude API in specs: Assistant.client
# fails unless a spec gives it answers (claude_streams / claude_creates),
# and no key is set unless a spec sets one (with_assistant_key).
module FakeClaude
  Usage = Struct.new(:input_tokens, :output_tokens, :cache_read_input_tokens, :cache_creation_input_tokens)
  Delta = Struct.new(:type, :text)
  Event = Struct.new(:type, :delta)
  Text = Struct.new(:type, :text)
  ToolUse = Struct.new(:type, :id, :name, :input)
  Message = Struct.new(:content, :stop_reason, :usage)

  USAGE = Usage.new(1_000, 100, 0, 0)

  # One streamed round: its text in pieces, then the whole message.
  class Stream
    def initialize(pieces, message) = (@pieces, @message = pieces, message)
    def each = @pieces.each { yield Event.new(:content_block_delta, Delta.new(:text_delta, it)) }
    def accumulated_message = @message
  end

  def claude_text(*pieces, stop_reason: :end_turn, usage: USAGE)
    Stream.new(pieces, Message.new([ Text.new(:text, pieces.join) ], stop_reason, usage))
  end

  def claude_reads_guide(key, said: "", usage: USAGE)
    Stream.new([ said ].compact_blank, Message.new([ ToolUse.new(:tool_use, "toolu_1", "read_guide", { key: }) ], :tool_use, usage))
  end

  # Each call to messages.stream answers the next round; the requests are kept.
  def claude_streams(*rounds)
    requests = []
    messages = double("messages")
    allow(messages).to receive(:stream) { |**params| requests << params.deep_dup; rounds.shift || raise("no more rounds") }
    allow(Assistant).to receive(:client).and_return(double("client", messages:))
    requests
  end

  def claude_creates(message)
    messages = double("messages", create: message)
    allow(Assistant).to receive(:client).and_return(double("client", messages:))
    messages
  end

  def with_assistant_key(key = "sk-test-abcd")
    stub_const("ENV", ENV.to_h.merge("ANTHROPIC_API_KEY" => key))
  end

  def turn_on_assistant
    PaidFeature.ensure_all!
    PaidFeature.find_by!(key: Assistant::FEATURE_KEY).update!(enabled: true)
  end
end

RSpec.configure do |config|
  config.include FakeClaude
  config.before do
    allow(Assistant).to receive(:client).and_raise(Anthropic::Errors::APIConnectionError.new(url: nil, message: "no outside services in tests"))
  end
end
