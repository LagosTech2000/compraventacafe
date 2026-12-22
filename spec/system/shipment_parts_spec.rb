require "rails_helper"

# «Repartir el camión» (Fernando, 2026-12-21): every buyer in one screen,
# with the bar of what the truck carried, what was split and what is left
# (shipment_split_controller.js).
RSpec.describe "Splitting a shipment among buyers", type: :system do
  let(:user) { create(:user, :admin) }
  let!(:other_buyer) { create(:buyer, name: "Otro Comprador") }
  # Left with (1,000 − 6) × 0.49 = 487.06 lb net.
  let(:shipment) { create(:shipment, departed_at: 1.day.ago) }

  before { sign_in_as(user) }

  it "weighs every buyer, shows what is left and sells them all at once" do
    visit sales_shipment_path(shipment)
    click_link "Repartir entre compradores"

    expect(page).to have_css("[data-split-summary]", text: "487.06 lb")
    # Part 1: (500 − 3) × 0.49 = 243.53 lb; at L 6,000 per 100 lb: L 14,611.80.
    fill_in "split_first_destination_gross_weight", with: "500"
    fill_in "split_first_destination_sacks", with: "6"
    fill_in "split_first_unit_price", with: "6000"
    fill_in "split_first_quintal_pounds", with: "100"
    within("[data-shipment-split-target=rows] [data-split-row]", match: :first) do
      expect(page).to have_css("[data-show=net]", text: "243.53 lb")
      expect(page).to have_css("[data-show=amount]", text: "L 14,611.80")
    end
    expect(page).to have_css("[data-split-left]", text: "243.53 lb")

    click_button "+ Agregar comprador"
    row = all("[data-shipment-split-target=rows] [data-split-row]").last
    within(row) do
      find("select[name$='[buyer_id]']").select("Otro Comprador")
      # (300 − 2) × 0.49 = 146.02 lb
      find("input[name$='[destination_gross_weight]']").fill_in(with: "300")
      find("input[name$='[destination_sacks]']").fill_in(with: "4")
      find("input[name$='[unit_price]']").fill_in(with: "5000")
      find("select[name$='[price_unit]']").select("Por libra")
      expect(page).to have_no_css("[data-field-box=quintalPounds]", visible: true)
      expect(page).to have_css("[data-show=amount]", text: "L 730,100.00")
    end
    expect(page).to have_css("[data-split-left]", text: "97.51 lb")
    expect(page).to have_no_css("[data-split-over]", visible: true)

    # Back to a warehouse: (200 − 2) × 0.49 = 97.02 lb with the local tare.
    choose "Regresa a bodega"
    fill_in "split_back_gross_weight", with: "200"
    fill_in "split_back_sacks", with: "2"
    expect(page).to have_css("[data-split-left]", text: "0.49 lb")

    fill_in "split_back_gross_weight", with: "400"
    expect(page).to have_css("[data-split-over]", visible: true)
    fill_in "split_back_gross_weight", with: "200"

    click_button "Guardar y vender"
    confirm_payment
    expect(page).to have_text("Guardado: se registraron 2 ventas.")
    expect(shipment.reload).to have_attributes(status: "sold", part_count: 2)
    expect(ShipmentReturn.sole.net_weight).to eq(BigDecimal("97.02"))
  end

  it "removes a buyer row" do
    visit edit_sales_shipment_split_path(shipment)
    click_button "+ Agregar comprador"
    expect(page).to have_css("[data-shipment-split-target=rows] [data-split-row]", count: 2)
    click_button "Quitar este comprador"
    expect(page).to have_css("[data-shipment-split-target=rows] [data-split-row]", count: 1)
  end
end
