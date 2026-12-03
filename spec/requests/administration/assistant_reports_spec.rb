require "rails_helper"

RSpec.describe "Reportes del Asistente de IA (Centro de control)" do
  let(:admin) { create(:user, :admin) }
  let!(:report) do
    AssistantReport.create!(user: admin, note: "No guarda", transcript: "Tú: Hola", summary: "Posible problema: no guarda.",
                            details: { "steps" => "1. Abrir" }, screen_title: "Compras", status: "new", app_version: "abc1234")
  end

  it "lists them only for user 1, who marks them resolved" do
    sign_in admin
    get administration_assistant_reports_path
    expect(response).not_to have_http_status(:ok)

    make_data_exporter(admin)
    get administration_assistant_reports_path
    expect(response.body).to include("No guarda", "Posible problema: no guarda.", "Pasos para repetirlo", "abc1234", "Tú: Hola")

    patch administration_assistant_report_path(report), params: { status: "resolved" }
    expect(report.reload).to have_attributes(status: "resolved", resolved_at: be_present)
    get administration_assistant_reports_path
    expect(response.body).to include("No hay reportes nuevos.")
  end

  it "lets only user 1 switch the assistant off for everybody and change its cap" do
    sign_in admin
    patch administration_assistant_setting_path, params: { control_setting: { assistant_on: "0" } }
    expect(ControlSetting.current.assistant_on).to be(true)

    make_data_exporter(admin)
    get root_path
    expect(response.body).to include("data-controller=\"assistant\"")

    patch administration_assistant_setting_path, params: { control_setting: { assistant_on: "0" } }
    expect(ControlSetting.current.assistant_on).to be(false)
    expect(AuditEvent.where(auditable: ControlSetting.current).last.changeset).to include("assistant_on" => [ true, false ])
    get root_path
    expect(response.body).not_to include("data-controller=\"assistant\"")
    post assistant_messages_path, params: { message: { content: "Hola" } }, as: :turbo_stream
    expect(AssistantMessage.count).to eq(0)
    get administration_assistant_reports_path
    expect(response.body).to include("Apagado", "Encender el Asistente")

    patch administration_assistant_setting_path, params: { control_setting: { assistant_on: "1", assistant_monthly_cap: "25.50" } }
    expect(ControlSetting.current).to have_attributes(assistant_on: true, assistant_monthly_cap: BigDecimal("25.50"))
    expect(Assistant.remaining_this_month).to eq(BigDecimal("25.50"))
    follow_redirect!
    expect(response.body).to include("Controles del Asistente guardados.", "Gastado: US$0.00 de US$25.50.")

    patch administration_assistant_setting_path, params: { control_setting: { assistant_monthly_cap: "0" } }
    expect(ControlSetting.current.assistant_monthly_cap).to eq(BigDecimal("25.50"))
    expect(flash[:alert]).to include("Tope mensual del Asistente")
  end

  it "lets only user 1 reset the cap's counter, which stays in the audit" do
    AssistantUsage.create!(user: admin, model_id: "claude-haiku-5-5", purpose: "answer", cost: 10, created_at: 1.minute.ago)
    sign_in admin
    post administration_assistant_spend_reset_path
    expect(Assistant.cap_reached?).to be(true)

    make_data_exporter(admin)
    get administration_assistant_reports_path
    expect(response.body).to include("Gastado: US$10.00 de US$10.00.", "Reiniciar contador")

    post administration_assistant_spend_reset_path
    expect(response).to redirect_to(administration_assistant_reports_path)
    expect(Assistant.cap_reached?).to be(false)
    expect(AuditEvent.where(auditable: ControlSetting.current).last.changeset).to have_key("assistant_spend_reset_at")
    follow_redirect!
    expect(response.body).to include("Contador reiniciado", "Gastado: US$0.00 de US$10.00.", "Cuenta desde que lo reiniciaste")
  end
end
