require "rails_helper"

# A dispatch of the business's fuel (supply_exit_controller.js, Fernando,
# 2026-11-22): a use of the business shows the vehicle and the purchase,
# asks the vehicle for fuel of the business and takes the purchase's.
RSpec.describe "Dispatching fuel to a vehicle", type: :system do
  let(:admin) { create(:user, :admin) }

  before { sign_in_as(admin) }

  it "asks the vehicle for fuel of the business and takes the purchase's vehicle" do
    gas = create(:supply, name: "Gasolina", unit: "litro", business_use: true)
    create(:supply_entry, supply: gas, quantity: 100, amount: 11_000)
    vehicle = create(:vehicle, plate: "HAA 1234")
    purchase = create(:purchase, vehicle:)

    visit new_sales_supply_exit_path
    expect(page).to have_no_select("supply_exit_vehicle_id")
    choose "Uso del negocio"
    select "Gasolina", from: "supply_exit_lines_attributes_0_supply_id"
    expect(find("#supply_exit_vehicle_id")[:required]).to be_truthy
    find("#supply_exit_purchase_id option[value='#{purchase.id}']").select_option
    expect(page).to have_select("supply_exit_vehicle_id", selected: vehicle.label)
    fill_in "supply_exit_lines_attributes_0_quantity", with: "30"
    click_button "Registrar salida"

    expect(page).to have_text("Salida registrada")
    expect(SupplyExit.last).to have_attributes(vehicle:, purchase:)
  end

  # «Despachar combustible» (Fernando, 2026-12-18): the vehicle first, then
  # it goes to the quantity of its last supply; it warns past the warehouse,
  # says the cost, and shows the purchase only when that vehicle went for
  # coffee that day.
  it "dispatches in three steps, starting on the vehicle's last supply" do
    gas = create(:supply, name: "Gasolina", unit: "litro", business_use: true)
    diesel = create(:supply, name: "Diesel", unit: "litro", business_use: true)
    create(:supply_entry, supply: gas, quantity: 100, amount: 11_000)
    create(:supply_entry, supply: diesel, quantity: 50, amount: 6_000)
    truck = create(:vehicle, plate: "HAA 1234", own: true)
    pickup = create(:vehicle, plate: "HBB 5678", own: true)
    create(:supply_exit, kind: "business_use", vehicle: truck, exited_on: Time.zone.today - 3, supply: diesel, quantity: 5)
    purchase = create(:purchase, vehicle: pickup)

    visit sales_fuel_dispatches_path
    click_link "Despachar combustible"
    within("dialog[open]") do
      expect(page).to have_text("Último: 5 litro de Diesel")
      find("[data-fuel-vehicle='#{truck.id}']").click
      expect(page.evaluate_script("document.activeElement.id")).to eq("fuel_quantity_#{diesel.id}")
      expect(page).to have_css("[data-fuel-dispatch-target='purchaseField'][hidden]", visible: :all)

      fill_in "fuel_quantity_#{diesel.id}", with: "80"
      expect(page).to have_text("No hay tanto en bodega: hay 45 litro.")
      fill_in "fuel_quantity_#{diesel.id}", with: "10"
      expect(page).to have_no_text("No hay tanto en bodega")
      expect(page).to have_css("[data-fuel-dispatch-target='cost']", text: "L 1,200.00")

      find("[data-fuel-vehicle='#{pickup.id}']").click
      expect(page).to have_select("supply_exit_purchase_id", with_options: [ "No fue por una compra" ])
      find("#supply_exit_purchase_id option[value='#{purchase.id}']").select_option
      click_button "Despachar"
    end

    expect(page).to have_text("Despacho registrado: Diesel × 10 litro a HBB 5678.")
    expect(SupplyExit.last).to have_attributes(vehicle: pickup, purchase:)
    expect(page).to have_css("[data-fuel-dispatches] tbody tr", count: 2)
  end

  it "asks a quantity before saving" do
    create(:supply_entry, supply: create(:supply, name: "Gasolina", unit: "litro", business_use: true), quantity: 10)
    truck = create(:vehicle, plate: "HAA 1234")
    visit new_sales_fuel_dispatches_path
    find("[data-fuel-vehicle='#{truck.id}']").click
    expect { click_button "Despachar" }.not_to change(SupplyExit, :count)
    expect(page.evaluate_script("document.querySelector('[data-fuel-dispatch-target=quantity]').validationMessage")).to eq("Escribe cuánto se despachó.")
  end
end
