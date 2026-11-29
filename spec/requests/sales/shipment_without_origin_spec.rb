require "rails_helper"

# Administrators may leave a shipment's local scale out (Fernando,
# 2026-11-12). Since 2026-11-29 its weight is then its lots' (gross and
# net), with the sacks typed and no shrink; without lots it is not saved.
# The ones saved empty before take nothing out of the stock until
# completed, even once sold, or take their lots' weight with a task.
RSpec.describe "Shipments without the local scale" do
  let(:admin) { create(:user, :admin) }
  let(:clerk) { create(:user).tap { create(:permission, user: it, module_key: "sales", can_read: true, can_create: true, can_update: true) } }
  let(:buyer) { create(:buyer) }
  let(:producer) { create(:producer) }
  let!(:purchase) { create(:purchase, producer:, gross_weight: 2_000, purchased_at: 1.hour.ago) }

  def page = Nokogiri::HTML(response.body)
  def stock = CoffeeStock.new.rows.find { it.coffee_state == "wet_parchment" }

  def params(**extra)
    { shipment: { buyer_id: buyer.id, departed_at: Time.current.change(sec: 0), coffee_state: "wet_parchment", transport_mode: "driver",
                  driver_name: "Pedro Lara", origin_weight_mode: "single", **extra } }
  end

  def invoice = @invoice ||= InvoiceIssuer.new(producer:, user: admin, purchase_ids: [ purchase.id ], payment_status: "pending").call.invoice

  # One saved empty before 2026-11-29.
  def empty_shipment
    create(:shipment, buyer:, created_by: admin).tap { it.update_columns(Shipment::ORIGIN_COLUMNS.index_with(nil)) }
  end

  it "takes the weight of what it carries, with the sacks typed and no shrink" do
    sign_in admin
    post sales_shipments_path, params: params(skip_origin: "1", origin_sacks: "12", invoice_ids: [ "", invoice.id.to_s ])
    shipment = Shipment.last
    expect(shipment).to have_attributes(origin_from_lots: true, origin_gross_weight: 2_000, origin_net_weight: purchase.net_weight, origin_sacks: 12)
    expect(shipment).not_to be_origin_missing
    expect(shipment.shrink_gross).to eq(0)
    expect(stock.gross_stock).to eq(0)

    get sales_shipment_path(shipment)
    expect(page.at_css("[data-origin-from-lots]")).to be_present

    shipment.update!(received_on: Time.zone.today, destination_gross_weight: 1_990, destination_sacks: 24, destination_humidity_percent: 51,
                     destination_damage_percent: 0, receiving: true)
    expect(shipment.net_difference).to be_present
  end

  it "is not saved without lots nor invoices, nor without its sacks" do
    sign_in admin
    post sales_shipments_path, params: params(skip_origin: "1", origin_sacks: "12")
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("marca los lotes o las facturas que lleva")
    post sales_shipments_path, params: params(skip_origin: "1", invoice_ids: [ "", invoice.id.to_s ])
    expect(response).to have_http_status(:unprocessable_content)
    expect(Shipment.count).to eq(0)
  end

  it "is not for other users: they must weigh it" do
    sign_in clerk
    post sales_shipments_path, params: params(skip_origin: "1")
    expect(response).to have_http_status(:unprocessable_content)
    expect(Shipment.count).to eq(0)
  end

  it "keeps the ones saved empty before out of the stock until completed", :all_records do
    stock_before = stock.stock
    shipment = empty_shipment
    expect(shipment).to be_origin_missing
    expect(stock.stock).to eq(stock_before)

    sign_in admin
    get sales_shipment_path(shipment)
    expect(page.at_css("[data-origin-missing]")).to be_present

    sign_in clerk
    patch sales_shipment_path(shipment), params: params(origin_gross_weight: "900", origin_sacks: "5", origin_humidity_percent: "51", origin_damage_percent: "0")
    expect(shipment.reload).not_to be_origin_missing
    expect(stock.stock).to eq(stock_before - shipment.origin_net_weight)
  end

  it "completes the local net of a sale afterwards" do
    shipment = empty_shipment
    shipment.update!(received_on: Time.zone.today, destination_gross_weight: 900, destination_sacks: 10, destination_humidity_percent: 51,
                     destination_damage_percent: 0, receiving: true)
    sale = SaleIssuer.new(buyer:, user: admin, shipment_ids: [ shipment.id ], sale: { price_unit: "pound", unit_price: "50", quintal_pounds: "120" }).call.sale
    expect(sale.origin_net_weight).to be_nil
    expect(SaleSummary.new(Sale.where(id: sale.id)).net_difference).to eq(0)

    sign_in admin
    patch sales_shipment_path(shipment), params: { shipment: { skip_origin: "0", origin_gross_weight: "1000", origin_sacks: "5", origin_weight_mode: "single",
                                                               origin_humidity_percent: "51", origin_damage_percent: "0" } }
    expect(shipment.reload).not_to be_origin_missing
    expect(sale.reload.origin_net_weight).to eq(shipment.origin_net_weight)
  end

  # The ones saved empty with lots take their lots' weight (Maintenance::OriginFromLots).
  it "gives the old empty ones with lots their lots' weight, and undoes it" do
    shipment = empty_shipment
    lot = create(:coffee_batch)
    lot.batch_invoices.create!(invoice:, percent: 100, created_by: admin)
    lot.update!(shipment:)

    task = Maintenance::OriginFromLots.new
    expect(task.sections.first.lines.join).to include("Remisión #{shipment.display_number}")
    changes = task.apply!
    expect(shipment.reload).to have_attributes(origin_from_lots: true, origin_gross_weight: 2_000, origin_net_weight: purchase.net_weight)

    Maintenance::OriginFromLots.revert!(changes)
    expect(shipment.reload).to be_origin_missing
    expect(shipment.origin_from_lots).to be(false)
  end
end
