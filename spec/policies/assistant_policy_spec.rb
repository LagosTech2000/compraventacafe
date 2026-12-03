require "rails_helper"

RSpec.describe AssistantPolicy do
  let(:admin) { create(:user, :admin) }

  it "is only for administrators, and only while its development is on" do
    expect(described_class.new(admin, :assistant).show?).to be(false)

    turn_on_assistant
    expect(described_class.new(admin, :assistant).show?).to be(true)
    expect(described_class.new(create(:user), :assistant).show?).to be(false)
    expect(described_class.new(create(:user, :admin, active: false), :assistant).create?).to be(false)
  end

  it "stays open to user 1 while it is off" do
    expect(described_class.new(make_data_exporter(admin), :assistant).show?).to be(true)
  end
end
