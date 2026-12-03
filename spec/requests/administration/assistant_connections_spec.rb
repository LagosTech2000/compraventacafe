require "rails_helper"

RSpec.describe "Probar conexión del Asistente de IA" do
  let(:admin) { create(:user, :admin) }

  before { sign_in admin }

  it "shows the key's last characters and what was spent" do
    turn_on_assistant
    with_assistant_key("sk-ant-abc-wxyz")
    AssistantUsage.create!(user: admin, model_id: "claude-haiku-5-5", purpose: "answer", cost: 1.5)
    get administration_site_setting_path
    expect(response.body).to include("Configurada (…wxyz)", "US$1.50", "US$8.50", "Haiku (económico)")
  end

  it "says whether the key works, without spending" do
    post administration_assistant_connection_path
    expect(flash[:alert]).to include("Falta la clave")

    with_assistant_key
    models = double(retrieve: true)
    allow(Assistant).to receive(:client).and_return(double(models:))
    post administration_assistant_connection_path
    expect(flash[:notice]).to eq("Conexión correcta: la clave funciona.")
    expect(models).to have_received(:retrieve).with("claude-haiku-5-5")
  end
end
