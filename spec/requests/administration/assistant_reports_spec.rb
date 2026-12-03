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
end
