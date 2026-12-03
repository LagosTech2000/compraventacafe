require "rails_helper"

RSpec.describe Assistant::Knowledge do
  subject(:knowledge) { described_class.new(create(:user, :admin)) }

  it "knows every screen and process guide, with an index line for each" do
    expect(knowledge.guides.keys).to include("screens.trading.purchases.index", "screens.assistants.show", "processes.purchase_lifecycle")
    expect(knowledge.index.lines.size).to eq(knowledge.guides.size)
  end

  it "gives a guide whole, with its steps, tips and effects" do
    guide = knowledge.guide("screens.trading.purchases.form")
    expect(guide).to include("Pasos:", "Cómo se calcula:", "Qué más cambia en el sistema:")
    expect(knowledge.guide("screens.nope")).to be_nil
  end

  it "leaves out the screens of a development that is off" do
    PaidFeature.ensure_all!
    expect(knowledge.exists?("screens.finance.owner_loans.index")).to be(false)

    PaidFeature.find_by!(key: "owner_loans").update!(enabled: true)
    expect(described_class.new(create(:user, :admin)).exists?("screens.finance.owner_loans.index")).to be(true)
  end

  it "names a page's screen like the help button" do
    expect(described_class.screen_key("trading/purchases", "new")).to eq("screens.trading.purchases.form")
  end
end
