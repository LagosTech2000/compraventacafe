require "rails_helper"

RSpec.describe Assistant::Responder do
  let(:user) { create(:user, :admin) }
  let(:conversation) { AssistantConversation.current_for(user) }
  let!(:question) { conversation.messages.create!(role: "user", content: "¿Cómo anulo una compra?", screen_key: "screens.trading.purchases.index") }
  let(:answer) { conversation.messages.create!(role: "assistant", status: "pending") }

  before { with_assistant_key }

  it "answers from the guides, reading another one when asked, and records what it cost" do
    requests = claude_streams(claude_reads_guide("screens.trading.purchases.show", said: "Déjame ver."),
                              claude_text("Abre la compra y toca **«Anular»**."))
    expect { described_class.new(answer).call }.to have_broadcasted_to(user).from_channel(AssistantChannel).at_least(:once)

    # What came before read_guide («I need to check…», 2026-12-04) is not the answer.
    expect(answer.reload).to have_attributes(status: "done", content: "Abre la compra y toca **«Anular»**.")
    first, second = requests
    expect(first[:model]).to eq("claude-haiku-5-5")
    expect(first[:thinking]).to eq(type: "disabled")
    expect(first[:system_].first[:text]).to include(I18n.t("assistant.refusals.not_designed"), "screens.trading.purchases.index")
    # Exact figures from «Cómo se calcula», and no talk about the guides (Fernando, 2026-12-03).
    expect(first[:system_].first[:text]).to include("never mention the guides", "give the exact figures", "Never call them approximate")
    # Nothing written before read_guide (2026-12-04).
    expect(first[:system_].first[:text]).to include("Call it without writing anything first")
    expect(first[:messages].last[:content].first[:text]).to include("<pantalla>", "# Compras", "<pregunta>\n¿Cómo anulo una compra?")
    expect(second[:messages].last[:content].first).to include(type: "tool_result", tool_use_id: "toolu_1")
    expect(second[:messages].last[:content].first[:content]).to include("Anular")
    expect(AssistantUsage.where(user:).count).to eq(2)
  end

  it "replaces an answer with code" do
    claude_streams(claude_text("Usa esto:\n```ruby\nPurchase.find(1)\n```"))
    described_class.new(answer).call
    expect(answer.reload.content).to eq(I18n.t("assistant.refusals.not_designed"))
  end

  it "uses Sonnet when the conversation chose it" do
    conversation.update!(model_key: "sonnet")
    requests = claude_streams(claude_text("Hola."))
    described_class.new(answer).call
    expect(requests.first[:model]).to eq("claude-sonnet-5-5")
    expect(requests.first).not_to have_key(:thinking)
  end

  it "says in Spanish when the account has no credits" do
    allow(Assistant).to receive(:client).and_raise(
      Anthropic::Errors::APIStatusError.for(url: nil, status: 402, headers: {}, body: { error: { type: "billing_error" } }, request: nil, response: nil)
    )
    described_class.new(answer).call
    expect(answer.reload).to have_attributes(status: "failed", content: "Disculpa, la cuenta del asistente se quedó sin créditos. Un administrador puede recargarla.")
  end
end
