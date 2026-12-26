require "rails_helper"

# The completion contract (Fernando, 2026-12-24). Every value here is made up.
RSpec.describe CompletionContract do
  let(:signer) { create(:user, :admin) }
  let(:contract) { create(:completion_contract, signer:, active: true) }
  let(:drawing) { signature_points }

  def accept = contract.accept!(name: "Persona Demo", dni: "0000-1111-22222", seen: contract.text_digest)
  def client_signs = accept && contract.sign_as_client!(signature: drawing, seen: contract.text_digest, ip: "127.0.0.1", device: "spec")
  def pays = contract.record_payment!(paid_on: Time.zone.today, payment_method: "cash")
  def developer_signs = contract.sign_as_developer!(name: "Otra Persona", dni: "0000111133333", signature: drawing, ip: "127.0.0.1", device: "spec")

  it "goes through its three steps, in order" do
    expect(contract.step).to eq(1)
    expect(pays).to be(false)
    expect(client_signs).to be(true)
    expect(contract.step).to eq(2)
    expect(developer_signs).to be(false)
    expect(pays).to be(true)
    expect(contract.step).to eq(3)
    expect(developer_signs).to be(true)
    expect(contract).to have_attributes(step: 4, completed?: true, intact?: true)
  end

  it "does not take a signature that is not one, nor of another text" do
    accept
    expect(contract.sign_as_client!(signature: "[[[1,1]]]", seen: contract.text_digest, ip: nil, device: nil)).to be(false)
    seen = contract.text_digest
    contract.update!(body: "<p>Otro texto</p>")
    expect(contract).not_to be_accepted
    expect(contract.sign_as_client!(signature: drawing, seen:, ip: nil, device: nil)).to be(false)
  end

  it "never changes once signed, and notices a change behind its back" do
    client_signs
    expect(contract.update(amount: 1)).to be(false)
    expect(contract.reload.destroy).to be(false)
    contract.update_columns(amount: 1)
    expect(contract.reload).not_to be_intact
  end

  it "can be voided with a reason before the developer signs, and the next one starts from its text" do
    client_signs
    expect(contract.void!("")).to be(false)
    contract.reload
    expect(contract.void!("Texto equivocado")).to be(true)
    expect(described_class.current).to be_nil
    expect(described_class.build_next.body).to eq(contract.body)
  end

  it "keeps the progress when turned off" do
    accept
    contract.update!(active: false)
    expect(described_class.holds?(signer)).to be(false)
    expect(contract.reload).to be_accepted
  end

  it "never writes what it says in the audit log" do
    client_signs
    log = AuditEvent.where(auditable: contract).map { it.attributes.to_json }.join
    expect(log).not_to be_empty
    expect(log).not_to include("Persona Demo", "0000111122222", "Texto de prueba")
  end

  it "makes the PDF" do
    client_signs
    expect(CompletionContractPdf.new(contract).render).to start_with("%PDF")
  end
end
