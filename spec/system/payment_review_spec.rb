require "rails_helper"

# «Revisar antes de guardar» (client, 2026-12-18): a payment first shows
# how the account and what is paid are now and how they stay after it.
RSpec.describe "Reviewing a payment before saving", type: :system do
  let(:admin) { create(:user, :admin) }
  let!(:account) { create(:money_account, name: "Caja principal", opening_balance: 10_000) }

  it "shows the account and the invoice now and after an abono, and saves only on confirming" do
    invoice = create(:invoice)
    balance = invoice.balance_due
    sign_in_as(admin)
    visit new_trading_invoice_payment_path(invoice)

    fill_in "invoice_payment_amount", with: "1000"
    select "Efectivo", from: "invoice_payment_payment_method"
    select "Caja principal", from: "invoice_payment_money_account_id"
    click_button "Registrar abono"

    within("[data-payment-review-dialog]") do
      expect(page).to have_css("[data-review-account]", text: "Caja principal")
      expect(page).to have_css("[data-review-account]", text: "L 10,000.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 9,000.00")
      expect(page).to have_css("[data-review-document-after]",
                               text: "L #{ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", balance - 1000))}")
      click_button "Revisar"
    end
    expect(InvoicePayment.count).to eq(0)

    click_button "Registrar abono"
    within("[data-payment-review-dialog]") { click_button "Confirmar y guardar" }
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(InvoicePayment.last).to have_attributes(amount: 1000, money_account: account)
  end

  it "says no account changes when the payment goes without one" do
    hauler = create(:hauler)
    create(:purchase, hauler:, gross_weight: 1_000)
    sign_in_as(admin)
    visit new_trading_hauler_payment_path(hauler)

    fill_in "hauler_payment_amount", with: "10"
    select "Efectivo", from: "hauler_payment_payment_method"
    find("#hauler_payment_money_account_id").find("option[value='']").select_option
    click_button "Registrar pago"
    within("[data-payment-review-dialog]") do
      expect(page).to have_content("Sin cuenta: no cambia el saldo de ninguna cuenta.")
      click_button "Confirmar y guardar"
    end
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(HaulerPayment.last.amount).to eq(10)
  end

  it "reviews invoicing paid on the spot, and not invoicing pending" do
    producer = create(:producer)
    create(:purchase, producer:, gross_weight: 146, price_per_pound: 60)
    sign_in_as(admin)
    visit new_trading_invoice_path(producer_id: producer.id)

    select "Cancelada", from: "invoice_payment_status"
    select "Efectivo", from: "invoice_payment_method"
    select "Caja principal", from: "invoice_money_account_id"
    click_button "Crear factura"
    within("[data-payment-review-dialog]") do
      expect(page).to have_css("[data-review-account-after]", text: "L 5,737.00")
      expect(page).to have_css("[data-review-document-after]", text: "L 0.00")
      click_button "Confirmar y guardar"
    end
    expect(page).to have_current_path(trading_invoice_path(Invoice.last))
    expect(Invoice.last).to be_paid
  end

  it "reviews «Guardar, facturar y pagar» and not «Crear Compra»" do
    zone = create(:zone, name: "El Rosario")
    producer = create(:producer, person: create(:person, first_names: "Ana", last_names: "Zelaya", zone:))
    sign_in_as(admin)
    visit new_trading_purchase_path
    pick_record "producer_search", producer.picker_label
    select "El Rosario", from: "purchase_zone_id"
    fill_in "purchase_gross_weight", with: "146"
    fill_in "purchase_price_per_pound", with: "60"
    select "Sin carrero", from: "purchase_hauler_choice"
    select "Efectivo", from: "settle_payment_method"
    select "Caja principal", from: "settle_money_account_id"

    within("main form") { click_button "Guardar, facturar y pagar" }
    within("[data-payment-review-dialog]") do
      expect(page).to have_css("[data-review-account-after]", text: "L 5,737.00")
      click_button "Confirmar y guardar"
    end
    expect(page).to have_current_path(%r{/trading/})
    expect(Invoice.last).to be_paid
  end
end
