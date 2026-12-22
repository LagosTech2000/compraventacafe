require "rails_helper"

# «Abonar con facturas» (client, 2026-12-21), from the loan and from the
# invoice; what it pays shows on the loan, the invoice and the purchase.
RSpec.describe "Loans invoice settlements" do
  let(:admin) { create(:user, :admin) }
  let(:today) { Time.zone.today }
  let(:producer) { create(:producer) }
  let!(:loan) { create(:loan, person: producer.person, cash_amount: 6_000, monthly_interest_rate: 0, disbursed_on: today - 30, due_on: today + 30) }
  let!(:invoice) { create(:invoice, producer:) }
  let(:purchase) { invoice.purchases.first }

  def page = Nokogiri::HTML(response.body)

  before { sign_in admin }

  it "opens from the loan with the pending invoices and their purchases" do
    get loans_loan_path(loan)
    expect(page.at_css("a[data-invoice-settlement-link]")["href"]).to eq(new_loans_loan_invoice_settlement_path(loan))

    get new_loans_loan_invoice_settlement_path(loan)
    expect(response).to have_http_status(:ok)
    section = page.at_css("[data-settlement-invoice='#{invoice.display_number}']")
    expect(section.text).to include("Factura #{invoice.display_number}", "Compra #{purchase.id}", "L 4,120.90")
    expect(page.at_css("[data-settlement-owed]").text).to eq("L 6,000.00")
  end

  it "opens from the invoice, one button per loan owed" do
    get trading_invoice_path(invoice)
    link = page.at_css("[data-invoice-loan-settlements] a")
    expect(link.text).to eq("Abonar al préstamo #{loan.id}")
    expect(link["href"]).to eq(new_loans_loan_invoice_settlement_path(loan, invoice_id: invoice.id))
  end

  it "pays by a % and shows it on the loan, the invoice and the purchase" do
    post loans_loan_invoice_settlement_path(loan, invoice_id: invoice.id),
         params: { loan_invoice_settlement: { paid_on: today.iso8601, shares: { purchase.id.to_s => { chosen: "1", by: "percent", percent: "25", amount: "" } } } }
    expect(response).to redirect_to(trading_invoice_path(invoice))
    expect(flash[:notice]).to eq("Abono de L 1,030.23 registrado con una compra.")
    expect(loan.payments.sole).to have_attributes(amount: BigDecimal("1030.23"), purchase:, payment_method: LoanPayment::COFFEE)

    get loans_loan_path(loan)
    expect(response.body).to include("compra #{purchase.id}")
    get trading_invoice_path(invoice)
    expect(response.body).to include("L 1,030.23")
    get trading_purchase_path(purchase)
    expect(response.body).to include("L 1,030.23")
  end

  it "says what is wrong and saves nothing" do
    post loans_loan_invoice_settlement_path(loan),
         params: { loan_invoice_settlement: { paid_on: today.iso8601, shares: { purchase.id.to_s => { chosen: "1", by: "amount", amount: "5000" } } } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Compra #{purchase.id}: no puede pasar de lo que tiene disponible (L 4,120.90).")
    expect(loan.payments.count).to eq(0)
  end

  it "is not offered without creating in loans, nor on a paid loan" do
    reader = create(:user).tap do |user|
      create(:permission, user:, module_key: "loans", can_read: true)
      create(:permission, user:, module_key: "trading", can_read: true)
    end
    sign_in reader
    get new_loans_loan_invoice_settlement_path(loan)
    expect(response).to redirect_to(root_path).or have_http_status(:forbidden)

    sign_in admin
    loan.update_columns(paid_off_on: today)
    get loans_loan_path(loan)
    expect(page.at_css("a[data-invoice-settlement-link]")).to be_nil
  end
end
