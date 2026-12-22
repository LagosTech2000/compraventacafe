require "rails_helper"

# A shipment sold in parts (Fernando, 2026-12-19), split in one screen,
# «Repartir el camión» (2026-12-21): the first buyer's scale is part 1;
# every other buyer is weighed on its own scale and sold at once; what is
# not sold can go back to a warehouse. All of it or nothing.
#
# The shipment left with (1,000 − 6) × 0.49 = 487.06 lb net.
RSpec.describe "Shipment sold in parts" do
  let(:admin) { create(:user, :admin) }
  let(:buyer) { create(:buyer, name: "Contrato SA") }
  let(:other_buyer) { create(:buyer, name: "Otro Comprador") }
  let(:account) { create(:money_account, opening_balance: 0) }
  let(:shipment) { create(:shipment, buyer:, departed_at: 1.day.ago) }
  # Part 1: (500 − 3) × 0.49 = 243.53 lb.
  let(:first) do
    { weight_note_number: "N-1", destination_gross_weight: "500", destination_sacks: "6",
      destination_humidity_percent: "51", destination_damage_percent: "0", price_unit: "quintal", quintal_pounds: "100", unit_price: "6000" }
  end
  # Part 2: (300 − 2) × 0.49 = 146.02 lb.
  let(:part) do
    { buyer_id: other_buyer.id, weight_note_number: "B-9", destination_gross_weight: "300", destination_sacks: "4",
      destination_humidity_percent: "51", destination_damage_percent: "0", price_unit: "quintal", quintal_pounds: "100", unit_price: "5000" }
  end

  def page = Nokogiri::HTML(response.body)

  def split(first: nil, rows: [], rest: "later", back: nil)
    patch sales_shipment_split_path(shipment), params: { split: { received_on: Time.zone.today, first:, rows: rows.each_with_index.to_h { |row, i| [ i.to_s, row ] },
                                                                  rest:, back: }.compact }
    shipment.reload
  end

  def sell_first_part = split(first:)

  before { sign_in admin }

  it "asks on arrival first whether it all goes to one buyer" do
    get edit_sales_shipment_arrival_path(shipment)
    choice = page.at_css("[data-split-choice]")
    expect(choice.text).to include("¿A quién se vende este camión?", "Todo a Contrato SA", "Repartido entre varios compradores")
    expect(choice.at_css("a[data-split-choice=split]")["href"]).to eq(edit_sales_shipment_split_path(shipment))

    get edit_sales_shipment_split_path(shipment)
    expect(response).to have_http_status(:ok)
    rows = page.css("[data-shipment-split-target=rows] [data-split-row]")
    expect(rows.size).to eq(1)
    expect(rows.first.text).to include("Parte 1", "Contrato SA")
  end

  it "weighs and sells every buyer at once" do
    split(first:, rows: [ part ])
    expect(shipment).to have_attributes(sold_in_parts: true, status: "selling", part_count: 2, left_to_sell: BigDecimal("97.51"))
    expect(shipment.sale).to have_attributes(buyer:, total: BigDecimal("14611.80"), payment_status: "pending") # 243.53 ÷ 100 × 6,000
    sale = ShipmentPart.sole.sale
    # 146.02 ÷ 100 × L 5,000
    expect(sale).to have_attributes(buyer: other_buyer, total: BigDecimal("7301.00"), net_weight: BigDecimal("146.02"))
    expect(flash[:notice]).to eq("Guardado: se registraron 2 ventas.")

    get sales_shipment_path(shipment)
    expect(page.at_css("#shipment-parts").text).to include("Repartida en 2 partes, todavía queda café", "Agregar comprador", "Regresar a bodega")
  end

  it "sells part 1 and leaves the rest to sell" do
    sell_first_part
    expect(shipment).to have_attributes(sold_in_parts: true, status: "selling", left_to_sell: BigDecimal("243.53"), part_count: 1)
    # While selling, part 1 takes its own pounds: no difference shown yet.
    expect(shipment.sale.lines.sole).to have_attributes(net_weight: BigDecimal("243.53"), origin_net_weight: BigDecimal("243.53"))
    expect(shipment.net_difference).to be_nil
  end

  it "adds another buyer later, then closes it" do
    sell_first_part
    get edit_sales_shipment_split_path(shipment)
    expect(page.at_css("[data-split-sold]").text).to include("Parte 1", "Contrato SA", "243.53 lb")
    expect(page.css("[data-shipment-split-target=rows] [data-split-row]")).to be_empty

    split(rows: [ part ])
    sale = ShipmentPart.sole.sale
    expect(shipment).to have_attributes(status: "selling", left_to_sell: BigDecimal("97.51"), part_count: 2)

    patch finish_sales_shipment_parts_path(shipment)
    shipment.reload
    expect(shipment).to have_attributes(status: "sold", left_to_sell: 0)
    # Finished: each part takes the local pounds in proportion to its net.
    # 487.06 × 146.02 ÷ 389.55 = 182.57
    expect(sale.lines.sole.reload.origin_net_weight).to eq(BigDecimal("182.57"))
    expect(shipment.net_difference).to eq(BigDecimal("-97.51"))

    patch reopen_sales_shipment_parts_path(shipment)
    expect(shipment.reload.status).to eq("selling")
  end

  it "closes it with «Ya no queda»" do
    split(first:, rows: [ part ], rest: "none")
    expect(shipment.status).to eq("sold")
    get sales_shipment_path(shipment)
    expect(page.at_css("[aria-label='Etapas de la salida']").text).to include("Repartida entre compradores: cobra cada venta desde su detalle.")
  end

  it "saves nothing when one row fails" do
    split(first:, rows: [ part.merge(unit_price: "") ])
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("[data-split-errors]").text).to include("Parte 2 · Otro Comprador:")
    expect(ShipmentPart.count).to eq(0)
    expect(Sale.count).to eq(0)
    expect(shipment).not_to be_received
    # What was typed stays.
    expect(page.at_css("#split_rows_0_destination_gross_weight")["value"]).to eq("300")
  end

  it "asks for something to save" do
    sell_first_part
    split
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Agrega un comprador o di qué pasa con lo que queda.")
  end

  it "keeps a weight note once per buyer" do
    split(first:, rows: [ part.merge(buyer_id: buyer.id, weight_note_number: "n- 1") ])
    expect(response).to have_http_status(:unprocessable_content)
    expect(ShipmentPart.count).to eq(0)
  end

  it "sells a part 1 weighed and left unsold" do
    shipment.update!(sold_in_parts: true, received_on: Time.zone.today, destination_gross_weight: 500, destination_sacks: 6,
                     destination_humidity_percent: 51, destination_damage_percent: 0)
    get sales_shipment_path(shipment)
    expect(page.at_css("[data-sell-part='1']")["href"]).to eq(edit_sales_shipment_split_path(shipment))
    get edit_sales_shipment_split_path(shipment)
    expect(page.at_css("[data-shipment-split-target=rows] [data-split-row]")["data-fixed-net"]).to eq("243.53")

    split(first: first.slice(:price_unit, :quintal_pounds, :unit_price))
    expect(shipment.sale.total).to eq(BigDecimal("14611.80"))
  end

  it "gives the part's pounds back when its sale is voided" do
    split(first:, rows: [ part ], rest: "none")
    ShipmentPart.sole.sale.void!(admin, reason: "Precio equivocado")
    expect(shipment.reload).to have_attributes(status: "selling", left_to_sell: BigDecimal("243.53"), part_count: 1)
    expect(ShipmentPart.sole).to be_voided
  end

  describe "back to a warehouse" do
    let(:warehouse) { create(:warehouse) }
    # (200 − 2) × 0.49 = 97.02 lb, with the local tare.
    let(:back) do
      { warehouse_id: warehouse.id, returned_at: Time.current.change(sec: 0), gross_weight: "200", sacks: "2",
        humidity_percent: "51", damage_percent: "0" }
    end

    it "returns the rest from «Repartir el camión»" do
      split(first:, rest: "return", back: back.except(:returned_at))
      expect(ShipmentReturn.sole).to have_attributes(net_weight: BigDecimal("97.02"), warehouse:)
      expect(shipment).to have_attributes(status: "sold", left_to_sell: 0)
    end

    it "brings the rest into stock and finishes the shipment" do
      sell_first_part
      get new_sales_shipment_coffee_return_path(shipment)
      expect(response).to have_http_status(:ok)

      post sales_shipment_coffee_return_path(shipment), params: { shipment_return: back }
      expect(ShipmentReturn.sole.net_weight).to eq(BigDecimal("97.02"))
      expect(shipment.reload).to have_attributes(status: "sold", left_to_sell: 0)
      expect(CoffeeStock.new(warehouse:, at: Time.current).row("wet_parchment").stock).to eq(BigDecimal("97.02"))
      # 243.53 + 97.02 − 487.06
      expect(shipment.net_difference).to eq(BigDecimal("-146.51"))
      entry = StockLedger.new(from: nil, to: Time.zone.today, warehouse:).entries.sole
      expect(entry).to have_attributes(kind: "shipment_return")
      lot = CoffeeLots.new.lots(warehouse_id: warehouse.id).sole
      expect(lot).to be_return
      expect(lot.net).to eq(BigDecimal("97.02"))
      get sales_shipment_path(shipment)
      expect(page.at_css("#shipment-parts").text).to include("lb regresaron a bodega")

      delete sales_shipment_coffee_return_path(shipment)
      expect(ShipmentReturn.count).to eq(0)
      expect(shipment.reload.status).to eq("selling")
    end

    it "is not removed once that coffee left the warehouse" do
      sell_first_part
      post sales_shipment_coffee_return_path(shipment), params: { shipment_return: back }
      create(:warehouse_transfer, from_warehouse: warehouse, gross_weight: 150)
      delete sales_shipment_coffee_return_path(shipment)
      expect(ShipmentReturn.count).to eq(1)
      expect(flash[:alert]).to include("ya no se quita el regreso")
    end
  end

  it "puts an expense on one part only" do
    split(first:, rows: [ part ], rest: "none")
    other = ShipmentPart.sole
    get new_sales_shipment_cost_path(shipment)
    expect(page.css("#shipment_cost_shipment_part_id option").map(&:text)).to eq([ "De toda la salida (se reparte por libras)", "Parte 2 · Otro Comprador" ])

    post sales_shipment_costs_path(shipment), params: { shipment_cost: { concept: "freight", pricing: "total", amount: "300", paid_on: Time.zone.today,
                                                                         payment_method: "cash", money_account_id: account.id, shipment_part_id: other.id } }
    expect(ShipmentCost.sole.shipment_part).to eq(other)
    costs = ShipmentCostSummary.new(shipment.reload).by_part
    expect(costs.map(&:own)).to eq([ 0, 300 ])
    expect(costs.map(&:shared)).to eq([ 0, 0 ])
  end

  it "shows in Tareas pendientes, the Inicio and the list while coffee is left" do
    sell_first_part
    get pending_work_path
    expect(page.at_css("#pending-selling_shipments").text).to include("Queda 243.53 lb", "Vendida en 1 parte")
    get root_path
    expect(response.body).to include("1 salida vendida en partes con café por vender")
    get sales_shipments_path(status: "selling")
    expect(page.css("[data-parts-status]").map { it.text.strip }.uniq).to eq([ "Queda por vender 243.53 lb" ])
    get sales_shipments_path(status: "received")
    expect(page.css("[data-parts-status]")).to be_empty
  end

  it "is only for who can sell" do
    weigher = create(:user).tap { create(:permission, user: it, module_key: "sales", submodule_key: "shipments", can_read: true, can_update: true) }
    sign_in weigher
    get edit_sales_shipment_split_path(shipment)
    expect(response).to redirect_to(root_path).or have_http_status(:forbidden)
    get edit_sales_shipment_arrival_path(shipment)
    expect(page.at_css("[data-split-choice]")).to be_nil
  end
end
