require "rails_helper"

# «Precio por definir» (client, 2026-12-18): a purchase is saved without a
# price; the price goes in when invoicing, one for the whole invoice that
# each purchase can change. None is invoiced without one.
RSpec.describe "Purchase price set when invoicing" do
  let(:user) do
    create(:user).tap do |u|
      create(:permission, user: u, module_key: "trading", can_read: true, can_create: true, can_update: true, can_destroy: true)
    end
  end
  let(:producer) { create(:producer) }

  before { sign_in user }

  def buy(price: "")
    post trading_purchases_path, params: { purchase: { producer_id: producer.id, purchased_at: Time.current, coffee_state: "wet_parchment",
                                                       weight_mode: "single", gross_weight: "146", humidity_percent: "51",
                                                       damage_percent: "0", price_per_pound: price, hauler_choice: "none" } }
    Purchase.last
  end

  it "saves a purchase without a price, with its weights and «Por definir» for its money" do
    purchase = buy
    expect(purchase).to have_attributes(price_per_pound: nil, total: 0, net_weight: BigDecimal("71.05"))
    expect(purchase).not_to be_priced

    get trading_purchase_path(purchase)
    expect(response.body).to include("Por definir")
    get trading_purchases_path
    expect(response.body).to include("Por definir")
  end

  it "shows it to invoice with the price pending, and in the pending work" do
    buy
    get new_trading_invoice_path(producer_id: producer.id)
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("[data-unpriced-notice]")).to be_present
    expect(page.at_css("#invoice_price")).to be_present

    get pending_work_path
    expect(Nokogiri::HTML(response.body).at_css("[data-unpriced]").text).to include("1 con precio por definir")
  end

  it "does not invoice a purchase without a price" do
    purchase = buy
    expect do
      post trading_invoices_path, params: { producer_id: producer.id, invoice: { purchase_ids: [ purchase.id ], payment_status: "pending" } }
    end.not_to change(Invoice, :count)
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("ninguna se factura sin precio")
    expect(purchase.reload).not_to be_invoiced
  end

  it "prices every purchase when invoicing, one changed apart, and recalculates their money" do
    first = buy
    second = buy(price: "50")

    post trading_invoices_path, params: { producer_id: producer.id,
                                          invoice: { purchase_ids: [ first.id, second.id ], payment_status: "pending",
                                                     prices: { first.id.to_s => "60", second.id.to_s => "62.5" } } }
    invoice = Invoice.last
    expect(response).to redirect_to(trading_invoice_path(invoice))
    expect(first.reload).to have_attributes(price_per_pound: 60, total: BigDecimal("4263.00"), invoice:)
    expect(second.reload).to have_attributes(price_per_pound: BigDecimal("62.5"), total: BigDecimal("4440.63"), invoice:)
    expect(invoice.amount_to_pay).to eq(BigDecimal("8703.63"))
  end

  it "undoes the prices when the invoice is not saved" do
    purchase = buy(price: "50")
    post trading_invoices_path, params: { producer_id: producer.id,
                                          invoice: { purchase_ids: [ purchase.id ], payment_status: "partial", payment_method: "cash",
                                                     amount: "999999", prices: { purchase.id.to_s => "70" } } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(purchase.reload.price_per_pound).to eq(50)
  end

  it "keeps «Guardar, facturar y pagar» from paying a purchase without a price" do
    create(:money_account)
    expect do
      post trading_purchases_path, params: { settle_now: "1", settle: { payment_method: "cash" },
                                             purchase: { producer_id: producer.id, purchased_at: Time.current, coffee_state: "wet_parchment",
                                                         weight_mode: "single", gross_weight: "146", humidity_percent: "51",
                                                         damage_percent: "0", price_per_pound: "", hauler_choice: "none" } }
    end.not_to change(Purchase, :count)
    expect(response.body).to include("ninguna se factura sin precio")
  end

  it "leaves a purchase without a price out of the day's average price" do
    buy(price: "60")
    buy
    expect(Purchase.average_prices_on(Time.zone.today)).to eq("wet_parchment" => 60.0)
  end

  it "warns, without stopping, when the producer has no DNI" do
    producer.person.update_columns(dni: nil)
    purchase = buy(price: "60")
    get new_trading_invoice_path(producer_id: producer.id)
    notice = Nokogiri::HTML(response.body).at_css("[data-missing-dni]")
    expect(notice.text).to include("no tiene DNI")
    expect(notice.at_css("a")["href"]).to eq(edit_trading_producer_path(producer))

    post trading_invoices_path, params: { producer_id: producer.id, invoice: { purchase_ids: [ purchase.id ], payment_status: "pending" } }
    expect(purchase.reload).to be_invoiced

    producer.person.update_columns(dni: "0801199912345")
    get new_trading_invoice_path(producer_id: producer.id)
    expect(Nokogiri::HTML(response.body).at_css("[data-missing-dni]")).to be_nil
  end
end
