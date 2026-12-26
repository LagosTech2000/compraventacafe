require "rails_helper"

# What the assistant reads of the audit log (Fernando, 2026-12-24).
RSpec.describe Assistant::AuditTrail do
  let(:admin) { create(:user, :admin, name: "Ana Demo") }
  let(:knowledge) { Assistant::Knowledge.new(admin) }

  def read(user = admin, **filters) = described_class.new(user, knowledge).read(filters)

  it "says who changed what, without private data" do
    person = Current.set(session: admin.sessions.create!) { create(:person, first_names: "Berta", dni: "0000111122222") }
    text = read(record_type: "Person", record_id: person.id)
    expect(text).to include("Ana Demo", "(dato privado)")
    expect(text).not_to include("0000111122222")
  end

  it "gives nothing to who may not read the audit log, nor user 1's own business to the others" do
    ControlSetting.current.update!(hourly_rate: 321)
    expect(read(create(:user))).to eq("No hay nada en la auditoría con esos filtros.")
    expect(read(record_type: "ControlSetting")).to eq("No hay nada en la auditoría con esos filtros.")
  end
end
