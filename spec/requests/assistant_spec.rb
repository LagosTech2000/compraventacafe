require "rails_helper"

RSpec.describe "Asistente de IA" do
  include ActiveJob::TestHelper

  let(:admin) { create(:user, :admin) }
  let(:streams) { { "Accept" => "text/vnd.turbo-stream.html" } }

  before do
    turn_on_assistant
    with_assistant_key
    sign_in admin
  end

  it "puts the button and the screen on every page of an administrator" do
    get root_path
    expect(response.body).to include('id="assistant"', '<meta name="assistant-screen" content="screens.dashboard.show">')

    get assistant_path, headers: { "Turbo-Frame" => "assistant-body" }
    expect(response.body).to include("Tu pregunta", "La IA puede cometer errores. Haz preguntas claras y puntuales.",
                                      "Enviar reporte al desarrollador", "Haiku (económico)")
  end

  it "is not there for other users or while it is off" do
    sign_in create(:user)
    get root_path
    expect(response.body).not_to include('id="assistant"')

    PaidFeature.update_all(enabled: false)
    sign_in admin
    get root_path
    expect(response.body).not_to include('id="assistant"')
    post assistant_messages_path, params: { message: { content: "Hola" } }, headers: streams
    expect(response).to redirect_to(root_path).or have_http_status(:forbidden)
  end

  it "answers a question about the screen it was asked on" do
    requests = claude_streams(claude_text("Toca «Nueva compra»."))
    perform_enqueued_jobs do
      post assistant_messages_path, params: { message: { content: "¿Cómo registro una compra?" }, screen: "screens.trading.purchases.index" },
                                    headers: streams
    end

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("¿Cómo registro una compra?")
    expect(AssistantMessage.order(:id).last).to have_attributes(role: "assistant", status: "done", content: "Toca «Nueva compra».")
    expect(requests.first[:messages].last[:content].first[:text]).to include("# Compras (screens.trading.purchases.index)")
  end

  it "ignores a screen the guides do not know" do
    post assistant_messages_path, params: { message: { content: "Hola" }, screen: "../../etc" }, headers: streams
    expect(AssistantMessage.find_by(role: "user").screen_key).to be_nil
  end

  it "refuses without a key, past the cap, while answering or with nothing to ask" do
    stub_const("ENV", ENV.to_h.except("ANTHROPIC_API_KEY"))
    post assistant_messages_path, params: { message: { content: "Hola" } }, headers: streams
    expect(response.body).to include("todavía le falta su clave")

    with_assistant_key
    post assistant_messages_path, params: { message: { content: "  " } }, headers: streams
    expect(response.body).to include("Cuéntame en qué te ayudo")

    post assistant_messages_path, params: { message: { content: "Hola" } }, headers: streams
    post assistant_messages_path, params: { message: { content: "Otra" } }, headers: streams
    expect(response.body).to include("estoy terminando la respuesta anterior")

    AssistantMessage.update_all(status: "done")
    AssistantUsage.create!(user: admin, model_id: "claude-haiku-5-5", purpose: "answer", cost: 10)
    post assistant_messages_path, params: { message: { content: "Hola" } }, headers: streams
    expect(response.body).to include("Este mes ya usamos todo lo disponible")
  end

  it "switches the model for this conversation and ends it, deleting its text" do
    patch assistant_path, params: { model_key: "sonnet" }, headers: streams
    expect(AssistantConversation.find_by(user: admin).model_key).to eq("sonnet")

    AssistantConversation.find_by(user: admin).messages.create!(role: "user", content: "Hola")
    delete assistant_path, headers: streams
    expect(AssistantMessage.count).to eq(0)
    expect(AssistantConversation.find_by(user: admin).model_key).to eq("haiku")
  end

  it "deletes the conversation on sign out" do
    AssistantConversation.current_for(admin).messages.create!(role: "user", content: "Hola")
    delete session_path
    expect(AssistantConversation.count).to eq(0)
  end

  it "sends a report to the developer, written up by the AI" do
    AssistantConversation.current_for(admin).messages.create!(role: "user", content: "No me deja anular")
    fields = { summary: "Posible problema: no anula.", attempted: "Anular", expected: "Que se anule", happened: "Un aviso", steps: "1. Abrir" }
    claude_creates(FakeClaude::Message.new([ FakeClaude::Text.new(:text, fields.to_json) ], :end_turn, FakeClaude::USAGE))

    perform_enqueued_jobs do
      post assistant_reports_path, params: { report: { note: "Sale un aviso" }, screen: "screens.trading.purchases.show" }, headers: streams
    end

    report = AssistantReport.last
    expect(report).to have_attributes(status: "new", summary: "Posible problema: no anula.", note: "Sale un aviso",
                                      screen_title: "Detalle de la compra", user: admin)
    expect(report.details).to include("happened" => "Un aviso")
    expect(report.transcript).to include("No me deja anular")
    expect(AssistantUsage.where(purpose: "report").count).to eq(1)
  end

  it "sends the report even when the AI cannot write it" do
    perform_enqueued_jobs { post assistant_reports_path, params: { report: { note: "Falla" } }, headers: streams }
    expect(AssistantReport.last).to have_attributes(status: "new", summary: nil, note: "Falla")
  end

  it "asks for something to report" do
    post assistant_reports_path, params: { report: { note: "" } }, headers: streams
    expect(response.body).to include("Cuéntame qué pasó")
    expect(AssistantReport.count).to eq(0)
  end
end
