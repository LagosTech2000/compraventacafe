require "rails_helper"

RSpec.describe Manual do
  let(:admin) { create(:user, :admin) }

  it "places every guide of the «?» button once, or leaves it out on purpose" do
    placed = described_class::PAGES.values.flat_map(&:values).flatten.flat_map { described_class.guide_keys(it) }
    expect(placed.tally.select { |_, times| times > 1 }).to be_empty

    flatten = ->(node, path) { node.key?(:title) ? [ path.join(".") ] : node.flat_map { |key, child| flatten.(child, path + [ key ]) } }
    all = I18n.t("help_guides").slice(:screens, :processes).flat_map { |kind, node| flatten.(node, [ kind ]) }
    left_out = all.select { |key| described_class::LEFT_OUT.any? { key.start_with?("screens.#{it}") } }
    expect(all - placed - left_out).to be_empty
  end

  it "shows each user only what they may open" do
    user = create(:user)
    expect(described_class.new(user).sections.map(&:key)).to eq([ "start" ])

    create(:permission, user:, module_key: "loans", can_read: true)
    reader = described_class.new(User.find(user.id))
    expect(reader.sections.map(&:key)).to eq(%w[start loans])
    expect(reader.section("loans").tasks.map(&:key)).to eq(%w[collect_loans simulate_loan])
    expect(reader.section("loans").guides.map(&:key)).not_to include("screens.loans.loans.form")
    expect(reader.task("cash_loan")).to be_nil

    create(:permission, user:, module_key: "finance", can_read: true, can_create: true, can_update: true, can_destroy: true)
    expect(described_class.new(User.find(user.id)).task("read_profit")).to be_nil
    expect(described_class.new(admin).task("read_profit")).to be_present
  end

  it "searches every word without minding accents or capitals, titles first" do
    found = described_class.new(admin).search("ANTICIPOS prestamos")
    expect(found.tasks.first.key).to eq("payroll_deductions")
    expect(described_class.new(admin).search("zzzz")).not_to be_any
    expect(described_class.new(admin).search("  ")).not_to be_any
  end

  it "gives the Asistente its tasks" do
    expect(Assistant::Knowledge.new(admin).guide("manual.cash_loan").to_s).to include("Dar un préstamo en efectivo")
  end
end
