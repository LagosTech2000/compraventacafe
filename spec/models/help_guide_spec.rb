require "rails_helper"

RSpec.describe HelpGuide do
  it "reads a screen guide from es.yml" do
    guide = described_class.for_screen("trading/purchases", "index")

    expect(guide.title).to eq("Compras")
    expect(guide.steps).not_to be_empty
  end

  it "shows the form guide while creating, editing or fixing errors" do
    %w[new create edit update].each do |action|
      expect(described_class.for_screen("trading/zones", action).key).to eq("help_guides.screens.trading.zones.form")
    end
  end

  it "falls back to the general guide for a screen without one" do
    expect(described_class.for_screen("errors", "show").key).to eq(HelpGuide::GENERAL_KEY)
  end

  it "reads process guides" do
    expect(described_class.process(:purchase_lifecycle).title).to eq("Etapas de una compra")
  end

  it "has a title, summary and steps in every guide" do
    guides = I18n.t("help_guides.screens").then do |screens|
      collect = ->(node, path) { node.key?(:title) ? [ path ] : node.flat_map { |k, v| collect.(v, "#{path}.#{k}") } }
      collect.(screens, "help_guides.screens")
    end
    guides += I18n.t("help_guides.processes").keys.map { |name| "help_guides.processes.#{name}" }

    (guides + [ HelpGuide::GENERAL_KEY ]).each do |key|
      guide = described_class.new(key)
      expect([ guide.title, guide.summary ]).to all(be_present), key
      expect(guide.steps).to be_present, key
    end
  end

  # «Qué más cambia en el sistema» (Fernando, 2026-12-02): the screens that
  # register, pay or void something say what else it changes.
  it "says what else changes where a screen registers, pays or voids something" do
    %w[
      trading.purchases.form trading.invoices.form trading.invoice_voids.form trading.invoice_payments.form
      trading.hauler_payments.form trading.retention_receipts.form sales.shipments.form sales.sales.form sales.sale_payments.form
      sales.coffee_conversions.form sales.stock_counts.form loans.loans.form loans.payments.form
      finance.expenses.form finance.account_transfers.form finance.staff_payments.form farms.payments.form
      administration.person_merges.form administration.business_day_closes.index assistants.show
    ].each do |screen|
      expect(described_class.new("help_guides.screens.#{screen}").effects).to be_present, screen
    end
  end

  # «Cómo se calcula» (Fernando, 2026-12-03): every screen that calculates
  # gives its exact formulas, so nobody (nor the Asistente de IA) guesses.
  it "gives the exact formulas where a screen calculates" do
    %w[
      screens.trading.purchases.form screens.trading.invoices.show screens.trading.haulers.show screens.trading.loan_settlements.form
      screens.trading.producers.show screens.sales.shipments.form screens.sales.arrivals.form screens.sales.shipments.show
      screens.sales.sales.form screens.sales.sales.show screens.sales.coffee_conversions.show screens.sales.stock_states.show
      screens.sales.stock_counts.form screens.sales.processing_costs.form screens.sales.shipment_costs.form screens.sales.buyer_advances.show
      screens.sales.supply_stocks.show screens.loans.loans.show screens.loans.payments.form screens.loans.simulations.show
      screens.loans.portfolios.show screens.farms.payrolls.show screens.farms.payments.form screens.finance.staff_payments.form
      screens.finance.staff_sheets.show screens.finance.cash_counts.form screens.finance.budgets.show screens.reports.reports.show
      processes.loan_interest processes.payer_score
    ].each do |key|
      expect(described_class.new("help_guides.#{key}").formulas).to be_present, key
    end
  end

  # The worked examples of the guides are what the code gives.
  describe "the guides' examples" do
    def formulas(key) = described_class.new("help_guides.#{key}").formulas.join(" ")

    it "of a purchase" do
      calculation = PurchaseCalculation.new(coffee_state: "wet_parchment", gross_weight: 4000, price_per_pound: 30,
                                            humidity_percent: 51, damage_percent: 3.5)
      expect([ calculation.tare, calculation.damage_weight, calculation.damage_amount, calculation.net_weight, calculation.quintals, calculation.total ])
        .to eq([ 25, BigDecimal("68.17"), BigDecimal("2045.10"), BigDecimal("1879.58"), BigDecimal("15.04"), BigDecimal("56387.40") ])
      expect(formulas("screens.trading.purchases.form")).to include("tara 25", "68.17 libras (L 2,045.10)", "peso neto 1,879.58 libras", "15.04 QQ", "L 56,387.40")
    end

    it "of a loan's interest" do
      loan = Loan.new(principal: 10_000, monthly_interest_rate: 5, disbursed_on: Date.new(2026, 1, 1), interest_grace: false)
      expect(LoanBalance.new(loan, as_of: Date.new(2026, 2, 15), payments: []).interest_owed).to eq(750)

      payment = LoanPayment.new(paid_on: Date.new(2026, 2, 15), interest_amount: 750, principal_amount: 1250)
      later = LoanBalance.new(loan, as_of: Date.new(2026, 3, 17), payments: [ payment ])
      expect([ later.principal_owed, later.interest_owed ]).to eq([ 8750, BigDecimal("437.50") ])
      expect(formulas("processes.loan_interest")).to include("L 750.00", "L 1,250.00 de capital", "L 8,750.00", "L 437.50")
    end

    it "of a sale by the quintal" do
      expect(Sale.amount_for(12_000, unit_price: 3600, price_unit: "quintal", quintal_pounds: 120)).to eq(360_000)
      expect(formulas("screens.sales.sales.form")).to include("L 360,000.00")
    end

    it "of the payer score" do
      expect(formulas("processes.payer_score")).to include("3 ÷ 4 × 100 = 75, Bueno")
      expect(PayerScore::CATEGORIES.find { |_, minimum| 75 >= minimum }.first).to eq(:good)
    end
  end
end
