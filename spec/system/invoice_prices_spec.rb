require "rails_helper"

# «Facturar compras» (client, 2026-12-18): one price for the invoice fills
# every marked purchase, one can be changed apart, and the money follows.
RSpec.describe "Prices when invoicing", type: :system do
  let(:admin) { create(:user, :admin) }

  def dom_id(record, prefix) = ActionView::RecordIdentifier.dom_id(record, prefix)

  it "fills every marked purchase with the invoice's price and invoices with one changed apart" do
    producer = create(:producer)
    first = create(:purchase, producer:, price_per_pound: nil, gross_weight: 146)
    second = create(:purchase, producer:, price_per_pound: nil, gross_weight: 146, purchased_at: 1.hour.ago)
    sign_in_as(admin)
    visit new_trading_invoice_path(producer_id: producer.id)

    expect(page).to have_css("[data-unpriced-notice]")
    expect(page).to have_css("[data-invoice-prices-cell='amount']", text: "Por definir", count: 2)

    fill_in "invoice_price", with: "60"
    expect(find_field(dom_id(first, :price)).value).to eq("60")
    expect(find_field(dom_id(second, :price)).value).to eq("60")
    expect(page).to have_css("[data-invoice-total]", text: "L 8,526.00")

    fill_in dom_id(second, :price), with: "62.5"
    expect(page).to have_css("[data-invoice-total]", text: "L 8,703.63")

    uncheck dom_id(second, :select)
    expect(page).to have_css("[data-invoice-total]", text: "L 4,263.00")
    check dom_id(second, :select)

    click_button "Crear factura"
    expect(page).to have_current_path(trading_invoice_path(Invoice.last))
    expect(second.reload.price_per_pound).to eq(BigDecimal("62.5"))
    expect(first.reload.price_per_pound).to eq(60)
  end

  it "asks the price of a marked purchase without one before saving" do
    producer = create(:producer)
    purchase = create(:purchase, producer:, price_per_pound: nil)
    sign_in_as(admin)
    visit new_trading_invoice_path(producer_id: producer.id)

    click_button "Crear factura"
    expect(find_field(dom_id(purchase, :price)).evaluate_script("this.validationMessage")).to eq("Pon el precio por libra de esta compra.")
    expect(Invoice.count).to eq(0)
  end
end
