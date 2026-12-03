require "rails_helper"

# The floating Asistente de IA (assistant_controller.js, AssistantChannel).
RSpec.describe "Asistente de IA" do
  around do |example|
    adapter = ActiveJob::Base.queue_adapter
    ActiveJob::Base.queue_adapter = :inline
    example.run
  ensure
    ActiveJob::Base.queue_adapter = adapter
  end

  before do
    turn_on_assistant
    with_assistant_key
  end

  it "answers, keeps the conversation across pages, sends a report and ends it" do
    claude_streams(claude_text("Ve a **Compras** ", "y toca «Nueva compra».\n\n1. Elige el productor.\n2. Guarda."))
    sign_in_as create(:user, :admin)

    find("button[aria-label='Asistente de IA']").click
    expect(page).to have_content("Estás en: Inicio")
    fill_in "Tu pregunta", with: "¿Cómo registro una compra?"
    find("#assistant-question").send_keys(:enter)
    expect(page).to have_css(".assistant-message-assistant ol li", text: "Elige el productor")
    expect(page).to have_css(".assistant-message-assistant strong", text: "Compras")

    accept_confirm(/unas 20 veces/) { select "Sonnet (más fino)", from: "Modelo" }
    expect(page).to have_select("Modelo", selected: "Sonnet (más fino)")

    find("button[aria-label='Ocultar']").click
    expect(page).to have_no_css("#assistant-panel")
    visit trading_purchases_path
    find("button[aria-label='Asistente de IA']").click
    expect(page).to have_content("Estás en: Compras")
    expect(page).to have_css(".assistant-message-user", text: "¿Cómo registro una compra?")

    claude_creates(FakeClaude::Message.new([ FakeClaude::Text.new(:text, { summary: "Posible problema: no guarda.", attempted: "Guardar",
                                                                          expected: "Que guarde", happened: "Nada", steps: "1." }.to_json) ],
                                           :end_turn, FakeClaude::USAGE))
    find("summary", text: "Enviar reporte al desarrollador").click
    fill_in "¿Qué pasó? (opcional si ya lo contaste en la conversación)", with: "No guarda"
    click_on "Enviar reporte"
    expect(page).to have_content("Reporte enviado al desarrollador.")
    expect(page).to have_content("Posible problema: no guarda.")
    expect(AssistantReport.last).to have_attributes(note: "No guarda", screen_key: "screens.trading.purchases.index")

    accept_confirm(/Se borrará el texto/) { click_on "Terminar conversación" }
    expect(page).to have_no_css(".assistant-message-user")
    expect(page).to have_select("Modelo", selected: "Haiku (económico)")
  end

  it "keeps Haiku when the cost warning is declined" do
    sign_in_as create(:user, :admin)
    find("button[aria-label='Asistente de IA']").click
    dismiss_confirm(/unas 20 veces/) { select "Sonnet (más fino)", from: "Modelo" }
    expect(page).to have_select("Modelo", selected: "Haiku (económico)")
    expect(AssistantConversation.last.model_key).to eq("haiku")
  end
end
