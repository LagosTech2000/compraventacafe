require "rails_helper"

# The Asistente de IA's records (Fernando, 2026-12-02): the open
# conversation, what each call cost and the monthly cap.
RSpec.describe "Assistant records" do
  let(:user) { create(:user, :admin) }

  it "prices a call from its tokens, by model" do
    usage = FakeClaude::Usage.new(1_000_000, 1_000_000, 1_000_000, 1_000_000)
    haiku = AssistantUsage.record!(user:, model: Assistant.model("haiku"), purpose: "answer", usage:)
    sonnet = AssistantUsage.record!(user:, model: Assistant.model("sonnet"), purpose: "answer", usage:)
    expect(haiku.cost).to eq(BigDecimal("0.735"))  # 0.10 + 0.50 + 0.01 + 0.125
    expect(sonnet.cost).to eq(BigDecimal("14.6"))  # 2 + 10 + 0.10 + 2.5
  end

  it "stops at US$10 a month, both models together" do
    AssistantUsage.create!(user:, model_id: "claude-haiku-5-5", purpose: "answer", cost: 6, created_at: 1.month.ago)
    AssistantUsage.create!(user:, model_id: "claude-haiku-5-5", purpose: "answer", cost: 6)
    expect(Assistant.cap_reached?).to be(false)
    expect(Assistant.remaining_this_month).to eq(4)

    AssistantUsage.create!(user:, model_id: "claude-sonnet-5-5", purpose: "answer", cost: 4)
    expect(Assistant.cap_reached?).to be(true)
    expect(Assistant::Usage.tooltip).to eq("Gastado: US$10.00 · Queda del tope de US$10.00: US$0.00")
  end

  it "counts the cap from user 1's last reset of the counter, within the month" do
    AssistantUsage.create!(user:, model_id: "claude-haiku-5-5", purpose: "answer", cost: 10, created_at: 1.hour.ago)
    expect(Assistant.cap_reached?).to be(true)

    ControlSetting.current.update!(assistant_spend_reset_at: Time.current)
    expect(Assistant.cap_reached?).to be(false)
    expect(Assistant.remaining_this_month).to eq(10)
    expect(AssistantUsage.month_by_user).to be_empty

    AssistantUsage.create!(user:, model_id: "claude-haiku-5-5", purpose: "answer", cost: 3, created_at: 1.minute.from_now)
    expect(Assistant.spent_this_month).to eq(3)

    ControlSetting.current.update!(assistant_spend_reset_at: 1.month.ago)
    expect(Assistant.reset_at).to be_nil
    expect(Assistant.spent_this_month).to eq(13)
  end

  it "keeps one conversation per user and forgets it after 24 hours without messages" do
    conversation = AssistantConversation.current_for(user)
    conversation.messages.create!(role: "user", content: "Hola")
    expect(AssistantConversation.current_for(user)).to eq(conversation)

    conversation.update!(last_message_at: 25.hours.ago)
    expect(AssistantConversation.current_for(user)).not_to eq(conversation)
    expect(AssistantMessage.count).to eq(0)
  end

  it "shows only the last four characters of the key" do
    with_assistant_key("sk-ant-secret-wxyz")
    expect(Assistant.key_hint).to eq("…wxyz")
  end
end
