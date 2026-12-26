require "rails_helper"

# The system paused for everyone but user 1 (Fernando, 2026-12-26), by its
# switch or while the completion contract waits for its signature.
RSpec.describe "System pause" do
  include ActiveSupport::Testing::TimeHelpers

  let(:developer) { make_data_exporter(create(:user, :admin)) }
  let(:admin) { create(:user, :admin) }
  let(:clerk) { create(:user) }

  def pause! = ControlSetting.current.update!(paused_at: Time.current)

  before { developer }

  it "keeps everyone out but user 1, who opens it again" do
    sign_in developer
    post administration_system_pause_path
    expect(SystemPause).to be_on
    get root_path
    expect(response).to have_http_status(:ok)

    sign_in clerk
    get root_path
    expect(response).to redirect_to(system_pause_path)
    get system_pause_path
    expect(response.body).to include("El sistema está en pausa", "comunícate con el desarrollador")
    get root_path, headers: { "Accept" => "application/json" }
    expect(response).to have_http_status(:forbidden)

    sign_in developer
    delete administration_system_pause_path
    sign_in clerk
    get system_pause_path
    expect(response).to redirect_to(root_path)
  end

  it "saves nothing while it is paused" do
    sign_in admin
    pause!
    expect { post administration_people_path, params: { person: { first_names: "Ana", last_names: "Demo" } } }.not_to change(Person, :count)
    expect(response).to redirect_to(system_pause_path)
  end

  it "reminds the administrators, not the rest, since when they use it and that what they asked for is ready" do
    travel_to Time.zone.local(2026, 12, 26, 10)
    survey = SatisfactionResponse.new(user: admin, satisfied: false, complete: false).tap { it.save!(validate: false) }
    SatisfactionResponseItem.new(satisfaction_response: survey, kind: "feature", module_key: "reports", urgency: "low", description: "Un reporte nuevo").save!(validate: false)
    ControlSetting.current.update!(paused_at: Time.current, first_used_on: Date.new(2026, 10, 3), survey_answered_for: true)
    sign_in admin
    get system_pause_path
    expect(response.body).to include("3 de octubre de 2026", "2 meses y 23 días", "Un reporte nuevo")
    sign_in clerk
    get system_pause_path
    expect(response.body).not_to include("2 meses", "Un reporte nuevo")
  end

  it "is only user 1's to change" do
    sign_in admin
    post administration_system_pause_path
    expect(SystemPause).not_to be_on
  end

  it "takes the signer to the contract and the rest to the pause, until it is signed or turned off" do
    contract = create(:completion_contract, signer: admin, active: true)
    sign_in clerk
    get root_path
    expect(response).to redirect_to(system_pause_path)
    get completion_contract_path
    expect(response).to redirect_to(root_path)

    sign_in admin
    get root_path
    expect(response).to redirect_to(completion_contract_path)
    patch completion_contract_path, params: { completion_contract: { client_name: "Persona Demo", client_dni: "0000111122222", text_digest: contract.text_digest } }
    patch sign_completion_contract_path, params: { completion_contract: { signature: signature_points, text_digest: contract.text_digest } }
    expect(contract.reload).to be_client_signed
    get root_path
    expect(response).to have_http_status(:ok)
    get download_completion_contract_path
    expect(response.media_type).to eq("application/pdf")
  end

  it "keeps the contract from other administrators" do
    create(:completion_contract, signer: create(:user, :admin))
    sign_in admin
    get administration_completion_contract_path
    expect(response).to redirect_to(root_path)
    get download_completion_contract_path
    expect(response).to redirect_to(root_path)
  end

  it "shows user 1 the preview of each step without saving" do
    contract = create(:completion_contract, signer: admin)
    sign_in developer
    [ nil, "sign", "signed" ].each do |step|
      get preview_administration_completion_contract_path(step:)
      expect(response).to have_http_status(:ok)
    end
    expect(response.body).to include("Siguiente paso: el pago")
    expect(contract.reload).not_to be_client_signed
  end
end
