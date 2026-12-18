require "rails_helper"

# Fuel and oil of the business (Fernando, 2026-11-22): a supply «De la
# empresa» is not lent; each dispatch is a use of the business with its
# vehicle and, optional, the purchase it went for; «Combustible» sums the
# liters by day and by vehicle, their cost and what is left.
RSpec.describe "Fuel of the business dispatched to the vehicles" do
  let(:admin) { create(:user, :admin) }
  let(:gas) { create(:supply, name: "Gasolina", unit: "litro", default_price: 110, business_use: true) }
  let(:truck) { create(:vehicle, plate: "HAA 1234") }
  let(:pickup) { create(:vehicle, plate: "HBB 5678") }

  def page = Nokogiri::HTML(response.body)

  def dispatch(quantity:, vehicle: nil, purchase: nil, on: Time.zone.today)
    post sales_supply_exits_path, params: { supply_exit: {
      kind: "business_use", exited_on: on, vehicle_id: vehicle&.id, purchase_id: purchase&.id,
      lines_attributes: { "0" => { supply_id: gas.id, quantity: } }
    } }
  end

  before do
    create(:supply_entry, supply: gas, quantity: 200, amount: 22_000) # L 110 per liter
    sign_in admin
  end

  it "asks the vehicle for fuel of the business and takes the purchase's" do
    expect { dispatch(quantity: 35) }.not_to change(SupplyExit, :count)
    expect(response.body).to include("el combustible o el aceite de la empresa va a un vehículo")

    purchase = create(:purchase, vehicle: pickup)
    dispatch(quantity: 20, purchase:)
    expect(SupplyExit.last).to have_attributes(vehicle: pickup, purchase:)

    get trading_purchase_path(purchase)
    expect(page.at_css("[data-purchase-vehicle]").text).to include("HBB 5678", "20 litro de Gasolina")
  end

  it "sums the liters by day and by vehicle, their cost and what is left" do
    dispatch(quantity: 35, vehicle: truck)
    dispatch(quantity: 20, vehicle: pickup)
    dispatch(quantity: 10, vehicle: truck, on: Time.zone.today - 1)

    get sales_fuel_dispatches_path(from: Time.zone.today - 5)
    expect(page.at_css("[data-fuel-stock='#{gas.id}'] dd").text.strip).to eq("135 litro")
    expect(page.at_css("[data-fuel-total='#{gas.id}'] dd").text.strip).to eq("65 litro")
    expect(page.at_css("[data-fuel-total='cost'] dd").text.strip).to eq("L 7,150.00")
    by_vehicle = page.css("[data-fuel-table='by_vehicle'] tbody tr").map { it.css("td").map { it.text.strip } }
    expect(by_vehicle.first).to include("45 litro", "2", "L 4,950.00")
    expect(by_vehicle.first.first).to start_with("HAA 1234")
    expect(page.css("[data-fuel-table='by_day'] tbody tr").size).to eq(2)

    get sales_fuel_dispatches_path(from: Time.zone.today - 5, vehicle_id: pickup.id)
    expect(page.at_css("[data-fuel-total='#{gas.id}'] dd").text.strip).to eq("20 litro")
  end

  it "offers the vehicle in «Nueva compra», the business's own first" do
    own = create(:vehicle, plate: "PROPIO 1", own: true)
    truck
    get new_trading_purchase_path
    options = page.css("#purchase_vehicle_id option").map(&:text)
    expect(options.first).to eq("Sin vehículo asignado")
    expect(options.second).to start_with(own.plate)
  end

  it "does not lend a supply of the business" do
    loan = build(:loan, cash_amount: 0, supply_items_attributes: [ { supply_id: gas.id, quantity: 2, unit_price: 110 } ])
    expect(loan).not_to be_valid
    expect(loan.errors.full_messages.to_sentence).to include("es de la empresa: no se presta")
  end

  it "marks a supply as of the business from the catalog" do
    supply = create(:supply)
    patch sales_supply_path(supply), params: { supply: { business_use: "1" } }
    expect(supply.reload).to be_business_use
    get sales_supplies_path
    expect(response.body).to include("De la empresa")
  end

  it "lets who sees Insumos see it, and nobody else", :all_records do
    viewer = create(:user).tap { create(:permission, user: it, module_key: "sales", submodule_key: "supplies", can_read: true) }
    sign_in viewer
    get sales_fuel_dispatches_path
    expect(response).to have_http_status(:ok)
    other = create(:user).tap { create(:permission, user: it, module_key: "sales", submodule_key: "shipments", can_read: true) }
    sign_in other
    get sales_fuel_dispatches_path
    expect(response).to redirect_to(root_path)
  end

  # Only a purchase of the dispatch's day that went with a vehicle (Fernando, 2026-11-23), and its cost.
  it "takes only a purchase of its day with a vehicle, and says what it cost" do
    yesterday = create(:purchase, vehicle: truck, purchased_at: 1.day.ago)
    no_vehicle = create(:purchase)
    get new_sales_supply_exit_path(kind: "business_use")
    options = page.css("#supply_exit_purchase_id option[data-day]").map { it["value"].to_i }
    expect(options).to include(yesterday.id)
    expect(options).not_to include(no_vehicle.id)

    dispatch(quantity: 10, purchase: yesterday)
    expect(response.body).to include("es de otro día")
    dispatch(quantity: 10, vehicle: truck, purchase: no_vehicle)
    expect(response.body).to include("no tiene vehículo")

    dispatch(quantity: 10, vehicle: truck)
    expect(SupplyExit.last.use_cost).to eq(1_100)
    get sales_supply_exit_path(SupplyExit.last)
    expect(response.body).to include("Costo del despacho", "L 1,100.00")
  end

  # «Despachar combustible» (Fernando, 2026-12-18): its own form, vehicle
  # first, one quantity per supply of the business; empty ones did not go.
  describe "«Despachar combustible»" do
    let(:oil) { create(:supply, name: "Aceite", unit: "galón", business_use: true) }

    def despachar(vehicle:, quantities:, on: Time.zone.today, purchase: nil)
      lines = quantities.each_with_index.to_h { |(supply, quantity), index| [ index.to_s, { supply_id: supply.id, quantity: } ] }
      post sales_fuel_dispatches_path, params: { supply_exit: { vehicle_id: vehicle&.id, exited_on: on, purchase_id: purchase&.id, lines_attributes: lines } }
    end

    it "shows the vehicles with their last dispatch, each supply with what is in the warehouse, and saves only what was typed" do
      oil
      create(:supply) # lent, not of the business
      dispatch(quantity: 15, vehicle: truck, on: Time.zone.today - 2)
      pickup

      get new_sales_fuel_dispatches_path
      expect(response).to have_http_status(:ok)
      expect(page.at_css("[data-fuel-vehicle='#{truck.id}']").text.squish).to include("HAA 1234", "Último: 15 litro de Gasolina")
      expect(page.at_css("[data-fuel-vehicle='#{pickup.id}']").text).to include("Todavía sin despachos")
      expect(page.at_css("#supply_exit_vehicle_id_#{truck.id}")["data-last-supply"]).to eq(gas.id.to_s)
      expect(page.css("[data-fuel-supply]").map { it["data-fuel-supply"].to_i }).to eq([ oil.id, gas.id ])
      expect(page.at_css("[data-fuel-supply='#{gas.id}']").text).to include("En bodega: 185 litro")
      expect(page.at_css("#fuel_quantity_#{oil.id}")["disabled"]).to be_present
      expect(page.at_css("[data-fuel-supply='#{oil.id}']").text).to include("No hay en bodega", "Registrar entrada")

      expect { despachar(vehicle: pickup, quantities: { gas => "25", oil => "" }) }.to change(SupplyExit, :count).by(1)
      exit = SupplyExit.last
      expect(exit).to have_attributes(kind: "business_use", vehicle: pickup, exited_on: Time.zone.today)
      expect(exit.lines.map { [ it.supply, it.quantity ] }).to eq([ [ gas, 25 ] ])
      expect(flash[:notice]).to eq("Despacho registrado: Gasolina × 25 litro a HBB 5678.")
    end

    it "asks the vehicle and a quantity, and never more than is in the warehouse" do
      expect { despachar(vehicle: nil, quantities: { gas => "10" }) }.not_to change(SupplyExit, :count)
      expect(response.body).to include("el combustible o el aceite de la empresa va a un vehículo")
      expect { despachar(vehicle: truck, quantities: { gas => "" }) }.not_to change(SupplyExit, :count)
      expect(response.body).to include("debe tener al menos un insumo")
      expect { despachar(vehicle: truck, quantities: { gas => "500" }) }.not_to change(SupplyExit, :count)
      expect(response.body).to include("pasa de lo que hay en bodega")
      lent = create(:supply)
      create(:supply_entry, supply: lent, quantity: 10)
      expect { despachar(vehicle: truck, quantities: { lent => "1" }) }.not_to change(SupplyExitLine, :count)
    end

    it "comes from a purchase with its vehicle, day and purchase, and from a daily close with its day" do
      purchase = create(:purchase, vehicle: pickup, purchased_at: 1.day.ago.change(hour: 9))
      get trading_purchase_path(purchase)
      expect(page.at_css("[data-purchase-vehicle] a")["href"]).to eq(new_sales_fuel_dispatches_path(purchase_id: purchase.id))

      get new_sales_fuel_dispatches_path(purchase_id: purchase.id)
      expect(page.at_css("#supply_exit_vehicle_id_#{pickup.id}")["checked"]).to be_present
      expect(page.at_css("#supply_exit_exited_on")["value"]).to eq(purchase.purchased_at.to_date.iso8601)
      expect(page.at_css("#supply_exit_purchase_id option[selected]")["value"]).to eq(purchase.id.to_s)

      despachar(vehicle: pickup, quantities: { gas => "12" }, on: purchase.purchased_at.to_date, purchase:)
      expect(SupplyExit.last).to have_attributes(purchase:, vehicle: pickup)

      get new_sales_fuel_dispatches_path(exited_on: (Time.zone.today - 3).iso8601)
      expect(page.at_css("#supply_exit_exited_on")["value"]).to eq((Time.zone.today - 3).iso8601)
      get new_sales_fuel_dispatches_path(exited_on: (Time.zone.today + 3).iso8601)
      expect(page.at_css("#supply_exit_exited_on")["value"]).to eq(Time.zone.today.iso8601)
    end

    it "lists each dispatch of the period on «Combustible», to open it" do
      dispatch(quantity: 35, vehicle: truck)
      dispatch(quantity: 10, vehicle: pickup, on: Time.zone.today - 1)
      get sales_fuel_dispatches_path(from: Time.zone.today - 5)
      rows = page.css("[data-fuel-dispatches] tbody tr")
      expect(rows.map { it.css("td")[1].text.strip }).to eq([ "HAA 1234", "HBB 5678" ])
      expect(rows.first.text).to include("Gasolina × 35 litro", "L 3,850.00")
      expect(rows.first.at_css("a")["href"]).to eq(sales_supply_exit_path(SupplyExit.dispatches.find_by(vehicle: truck)))
      expect(page.css("a").find { it.text.strip == "Despachar combustible" }["href"]).to eq(new_sales_fuel_dispatches_path)

      get sales_supply_exit_path(SupplyExit.dispatches.find_by(vehicle: truck))
      expect(page.at_css("h1").text).to start_with("Despacho de combustible")
    end

    it "is only for who registers in Insumos", :all_records do
      viewer = create(:user).tap { create(:permission, user: it, module_key: "sales", submodule_key: "supplies", can_read: true) }
      sign_in viewer
      get new_sales_fuel_dispatches_path
      expect(response).to redirect_to(root_path)
      expect { despachar(vehicle: truck, quantities: { gas => "1" }) }.not_to change(SupplyExit, :count)
    end
  end
end
