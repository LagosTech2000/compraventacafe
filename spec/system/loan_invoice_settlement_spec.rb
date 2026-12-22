require "rails_helper"

# «Abonar con facturas» (client, 2026-12-21): a % of a purchase fills its
# lempiras and the other way around, each row says what is left, and the
# button says why it is off.
RSpec.describe "Paying a loan with pending invoices", type: :system do
  let(:admin) { create(:user, :admin) }
  let(:today) { Time.zone.today }
  let(:producer) { create(:producer) }
  let!(:loan) { create(:loan, person: producer.person, cash_amount: 6_000, monthly_interest_rate: 0, disbursed_on: today - 30, due_on: today + 30) }
  let!(:first_purchase) { create(:purchase, producer:) }
  let!(:second_purchase) { create(:purchase, producer:) }
  let!(:invoice) { create(:invoice, producer:, purchases: [ first_purchase, second_purchase ]) }

  it "fills the % and the lempiras from each other and pays several purchases at once" do
    sign_in_as(admin)
    visit loans_loan_path(loan)
    click_link "Abonar con facturas"

    expect(page).to have_css("[data-settlement-reason]", text: "Elige al menos una compra.")
    expect(page).to have_button("Registrar abonos", disabled: true)

    check "Abonar con la compra #{first_purchase.id}"
    fill_in "Porcentaje de la compra #{first_purchase.id}", with: "50"
    expect(page).to have_field("Lempiras de la compra #{first_purchase.id}", with: "2060.45")
    expect(page).to have_css("##{ActionView::RecordIdentifier.dom_id(first_purchase, :share)} [data-share-note]", text: "Le quedan L 2,060.45")

    check "Abonar con la compra #{second_purchase.id}"
    fill_in "Lempiras de la compra #{second_purchase.id}", with: "4000"
    expect(page).to have_css("[data-settlement-reason]", text: "Los abonos pasan de lo que debe el préstamo.")
    fill_in "Lempiras de la compra #{second_purchase.id}", with: "1000"
    expect(page).to have_field("Porcentaje de la compra #{second_purchase.id}", with: "24.2665")
    expect(page).to have_css("[data-settlement-total]", text: "L 3,060.45")

    click_button "Registrar abonos"
    expect(page).to have_text("2 abonos por L 3,060.45 registrados con las compras.")
    expect(loan.payments.order(:id).map(&:amount)).to eq([ BigDecimal("2060.45"), BigDecimal("1000") ])
  end
end
