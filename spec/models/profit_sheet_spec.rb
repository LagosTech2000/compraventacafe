require "rails_helper"

# «Utilidad» (Fernando, 2026-12-24): what adds less what takes away, each
# line with its switch.
RSpec.describe ProfitSheet do
  let(:today) { Time.zone.today }
  let(:range) { (today - 5)..today }

  def sheet(off: []) = described_class.new(range:, off:)
  def amount(key, **) = sheet(**).lines.find { it.key == key }.amount

  it "counts a sale once: pending in the coffee, then as collected" do
    sale = create(:sale)
    expect(amount("sales")).to eq(0)
    expect(sheet.receivable_after - sheet.receivable_before).to eq(sale.reload.balance_due)

    before = sheet.profit
    create(:sale_payment, sale:, amount: 1_000)
    expect(amount("sales")).to eq(1_000)
    expect(sheet.profit).to eq(before)
  end

  it "takes away expenses and investments and adds other income, only of the period" do
    create(:expense, amount: 500)
    create(:expense, kind: "investment", amount: 200)
    create(:expense, amount: 70, spent_on: today - 10)
    create(:other_income, amount: 1_000)
    expect([ amount("expenses"), amount("investments"), amount("other_incomes") ]).to eq([ 500, 200, 1_000 ])
    expect(sheet.profit).to eq(300)
  end

  it "leaves out of the profit what is switched off, and ignores unknown keys" do
    create(:expense, amount: 500)
    create(:other_income, amount: 1_000)
    off = sheet(off: %w[expenses other])
    expect(off.off).to eq(%w[expenses])
    expect(off.profit).to eq(1_000)
    expect(amount("expenses", off: %w[expenses])).to eq(500)
  end

  it "counts the coffee bought and what is still in stock" do
    purchase = create(:purchase)
    expect(amount("purchases")).to eq(purchase.total)
    expect(sheet.stock_after - sheet.stock_before).to eq(purchase.total)
    expect(sheet.unpriced_count).to eq(0)
  end

  it "shows the owners' loans only once that development is on" do
    PaidFeature.ensure_all!
    expect(sheet.lines.map(&:key)).not_to include(*described_class::OWNERS)
    PaidFeature.find_by!(key: "owner_loans").update!(enabled: true)
    Current.locked_submodules = nil
    expect(described_class.new(range:).lines.map(&:key)).to include(*described_class::OWNERS)
  end
end
