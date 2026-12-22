require "rails_helper"

# «Abonar con facturas» (client, 2026-12-21): one loan, paid with purchases
# of the producer's invoices still to pay, by an amount or a % of each.
RSpec.describe LoanInvoiceSettlement do
  let(:user) { create(:user) }
  let(:producer) { create(:producer) }
  let(:today) { Time.zone.today }
  let!(:loan) { create(:loan, person: producer.person, cash_amount: 6_000, monthly_interest_rate: 0, disbursed_on: today - 30, due_on: today + 30) }
  # Each purchase: 146 lb at 51 % and L 58 → L 4,120.90.
  let!(:first_purchase) { create(:purchase, producer:) }
  let!(:second_purchase) { create(:purchase, producer:) }
  let!(:invoice) { create(:invoice, producer:, purchases: [ first_purchase, second_purchase ]) }

  def settle(shares, **options)
    described_class.new(loan:, user:, shares:, **options)
  end

  def share(amount: nil, percent: nil)
    { chosen: "1", by: percent ? "percent" : "amount", percent: percent.to_s, amount: amount.to_s }
  end

  it "lists the pending invoices of the person with the purchases that still have money" do
    paid_purchase = create(:purchase, producer:)
    create(:invoice, producer:, purchases: [ paid_purchase ], payment_status: "paid", paid_on: today)
    create(:purchase, producer:) # not invoiced
    settlement = settle({})
    expect(settlement.invoices.map(&:first)).to eq([ invoice ])
    expect(settlement.purchases).to eq([ first_purchase, second_purchase ])
    expect(settlement.owed).to eq(6_000)
  end

  it "only lists the purchases of the invoice it comes from" do
    other = create(:invoice, producer:)
    expect(settle({}, invoice: other).purchases).to eq(other.purchases.to_a)
  end

  it "pays the loan with an amount of one purchase and a % of another, each a coffee payment" do
    settlement = settle({ first_purchase.id => share(amount: "1,000"), second_purchase.id => share(percent: "50") })
    expect(settlement.save).to be(true)
    payments = loan.payments.order(:id)
    expect(payments.map(&:amount)).to eq([ BigDecimal("1000"), BigDecimal("2060.45") ])
    expect(payments.map(&:purchase)).to eq([ first_purchase, second_purchase ])
    expect(payments.map(&:payment_method).uniq).to eq([ LoanPayment::COFFEE ])
    expect(payments.map(&:money_account_id).uniq).to eq([ nil ])
    expect(invoice.reload.amount_to_pay).to eq(BigDecimal("8241.80") - BigDecimal("3060.45"))
  end

  it "takes what is left of a purchase when a % passes it only by the rounding" do
    create(:loan_payment, loan:, purchase: first_purchase, amount: BigDecimal("0.01"), payment_method: LoanPayment::COFFEE)
    settlement = settle({ first_purchase.id => share(percent: "100") })
    expect(settlement.save).to be(true)
    expect(loan.payments.order(:id).last.amount).to eq(BigDecimal("4120.89"))
  end

  it "never passes what a purchase has, what the loan owes, or nothing at all" do
    over_purchase = settle({ first_purchase.id => share(amount: "4200") })
    expect(over_purchase.save).to be(false)
    expect(over_purchase.errors.full_messages.first).to include("Compra #{first_purchase.id}", "L 4,120.90")

    over_loan = settle({ first_purchase.id => share(amount: "4000"), second_purchase.id => share(amount: "2500") })
    expect(over_loan.save).to be(false)
    expect(over_loan.errors.full_messages.first).to include("L 6,000.00")

    expect(settle({}).save).to be(false)
    expect(loan.payments.count).to eq(0)
  end

  it "never passes what the invoice still pays out when it already has payments" do
    invoice.payments.create!(amount: 7_000, paid_on: today, payment_method: "cash", created_by: user)
    settlement = settle({ first_purchase.id => share(amount: "800"), second_purchase.id => share(amount: "800") })
    expect(settlement.save).to be(false)
    expect(settlement.errors.full_messages.first).to include("Factura #{invoice.display_number}", "L 1,241.80")
  end

  it "saves all payments or none" do
    settlement = settle({ first_purchase.id => share(amount: "100"), second_purchase.id => share(amount: "100") })
    allow(settlement).to receive(:create_payments).and_wrap_original do |original|
      original.call
      settlement.errors.add(:base, :nothing_to_pay)
      false
    end
    expect(settlement.save).to be(false)
    expect(loan.payments.count).to eq(0)
  end
end
