require "rails_helper"

# The company's fuel in the cost of the shipments (client and Fernando,
# 2026-12-21): each dispatch is split among the shipments of that day by
# the net pounds that left; a day without shipments, it stays a general
# expense; only from ShipmentFuel::STARTS_ON.
RSpec.describe "Fuel dispatched, in the cost of the day's shipments" do
  let(:admin) { create(:user, :admin) }
  let(:gas) { create(:supply, name: "Gasolina", unit: "litro", default_price: 110, business_use: true) }
  let(:truck) { create(:vehicle, plate: "HAA 1234") }

  def page = Nokogiri::HTML(response.body)

  def dispatch(quantity:, on: Time.zone.today)
    create(:supply_exit, kind: "business_use", person: nil, payment_method: nil, money_account: nil, exited_on: on, vehicle: truck,
                         lines: [ build(:supply_exit_line, supply: gas, quantity:, unit_price: nil) ])
  end

  before do
    create(:supply_entry, supply: gas, quantity: 200, amount: 22_000) # L 110 per liter
    create(:purchase, gross_weight: 4_000)
    sign_in admin
  end

  it "splits each dispatch by the net pounds of the day's shipments, the last one taking the cents" do
    big = create(:shipment, origin_gross_weight: 1_000, origin_sacks: 6) # (1,000 − 6) × 0.49 = 487.06 lb
    small = create(:shipment, origin_gross_weight: 500, origin_sacks: 3) # (500 − 3) × 0.49 = 243.53 lb
    create(:shipment, origin_gross_weight: 800, origin_sacks: 5).update!(voided_at: Time.current, voided_by: admin)
    fuel = dispatch(quantity: 35) # 35 × L 110 = L 3,850

    # 3,850 × 487.06 ÷ 730.59 = 2,566.67; the last: 3,850 − 2,566.67
    shares = ShipmentFuel.new(days: [ Time.zone.today ])
    expect(shares.amount_for(big)).to eq(2_566.67)
    expect(shares.amount_for(small)).to eq(1_283.33)
    expect(ShipmentCostSummary.new(small).other_costs).to eq(1_283.33)

    get sales_shipment_path(small)
    expect(page.at_css("[data-fuel-share]").text.squish).to include("Combustible del día", "Despacho, por libras", "L 1,283.33")
    expect(page.at_css("[data-cost='costs'] dd").text).to include("1,283.33")

    get sales_supply_exit_path(fuel)
    rows = page.css("[data-fuel-shares] tbody tr").map { it.text.squish }
    expect(rows).to contain_exactly(include("Remisión #{big.display_number}", "L 2,566.67"), include("Remisión #{small.display_number}", "L 1,283.33"))
  end

  it "leaves a day without shipments as a general expense, and the shipments of before as they were" do
    fuel = dispatch(quantity: 10)
    get sales_supply_exit_path(fuel)
    expect(page.at_css("[data-fuel-general]").text).to include("Ese día no hubo salidas: queda como gasto general.")

    before_start = ShipmentFuel::STARTS_ON - 1
    old = create(:shipment, departed_at: before_start.in_time_zone.change(hour: 10))
    old_fuel = dispatch(quantity: 5, on: before_start)
    expect(ShipmentCostSummary.new(old).fuel).to eq(0)
    get sales_supply_exit_path(old_fuel)
    expect(page.at_css("[data-fuel-shares]")).to be_nil
  end
end
