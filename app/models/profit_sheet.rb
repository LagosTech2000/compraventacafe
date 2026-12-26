# «Utilidad» (Control financiero; client, 2026-12-18: everything is a cost
# and the coffee not sold yet counts; Fernando, 2026-12-24: each thing with
# its own switch, so the owners see the figures they want to see).
#
#   profit = what adds − what takes away, of the lines switched on
#
# The coffee bought counts paid or not; everything else goes by the money
# that moved (MoneyMovements), so each figure can be checked on the list it
# comes from (Part#route).
#
# - Coffee is the coffee in stock and the sales pending collection
#   (Fernando, 2026-12-24), so a sale moves from here to «Ventas cobradas»
#   as it is collected and is never counted twice.
# - Both count by their change: the stock, its value at the end of the
#   period less its value at the start (CoffeeLots). The whole value every
#   week would count the same coffee again. What is in process counts, and
#   what left on a shipment until it is sold: it is still the business's.
# - A loan paid with coffee or from a payroll counts as collected, because
#   the purchase and the pay count whole.
# - A buyer's advance is not income (the sale it pays is); transfers and
#   cash counts are neither.
class ProfitSheet
  # What a line is made of, with the page that shows it: route is
  # [ path helper, params ].
  Part = Data.define(:key, :amount, :route)

  Line = Data.define(:key, :kind, :parts) do
    def amount = parts.sum(0.to_d, &:amount)
    def adds? = kind == "adds"
  end

  ADDS = %w[sales coffee_stock loan_principal loan_interest supply_sales other_incomes owner_loans].freeze
  SUBTRACTS = %w[purchases hauler_commissions processing shipping loans farm_payrolls farm_expenses staff expenses investments
                 owner_interest owner_principal].freeze
  KEYS = (ADDS + SUBTRACTS).freeze

  # The money a bank lends the owners counts from the start (Fernando,
  # 2026-12-24), like everything else.
  OWNERS = %w[owner_loans owner_interest owner_principal].freeze
  # The money that goes out and comes back with the loans, the ones given
  # and the owners' own; never their interest.
  LENT = %w[loans loan_principal owner_loans owner_principal].freeze

  PRESETS = {
    "all" => KEYS,
    "without_loans" => KEYS - LENT,
    "coffee" => %w[sales coffee_stock purchases hauler_commissions processing shipping],
    "none" => []
  }.freeze

  attr_reader :range, :off

  # range: whole days, both ends given. off: the keys switched off.
  def initialize(range:, off: [])
    @range = range
    @off = off & KEYS
  end

  def lines
    @lines ||= keys.map { |key| Line.new(key:, kind: ADDS.include?(key) ? "adds" : "subtracts", parts: send("#{key}_parts")) }
  end

  # { preset => the keys it switches off }
  def presets_off = PRESETS.transform_values { KEYS - it }

  def on?(line) = off.exclude?(line.key)
  def adds = lines.select(&:adds?)
  def subtracts = lines.reject(&:adds?)
  def adds_total = total(adds)
  def subtracts_total = total(subtracts)
  def profit = adds_total - subtracts_total

  # Purchases of the period without a price yet: they cost 0 until then.
  def unpriced_count = @unpriced_count ||= purchases.unpriced.count

  # What the buyers owe of the sales made up to a day.
  def receivable_before = @receivable_before ||= receivable(range.begin - 1)
  def receivable_after = @receivable_after ||= receivable(range.end)

  def stock_before = @stock_before ||= stock_value(range.begin.in_time_zone.beginning_of_day - 1.second)
  def stock_after = @stock_after ||= stock_value([ range.end.in_time_zone.end_of_day, Time.current ].min)

  private
    # The owners' loans are a development quoted apart (PaidFeature).
    def keys = PaidFeature.locked?("finance.owner_loans") ? KEYS - OWNERS : KEYS

    def total(lines) = lines.select { on?(it) }.sum(0.to_d, &:amount)
    def dates = { from: range.begin.iso8601, to: range.end.iso8601 }
    def part(key, amount, route) = Part.new(key:, amount: amount.to_d, route:)

    # The money of a source of Movimientos, in or out.
    def money(source) = part(source, movements.fetch(source, 0), [ :finance_movements_path, { source:, **dates } ])

    MONEY = %w[sale_payments supply_sales other_incomes owner_loans processing_costs shipment_costs trip_payments loans payroll_payments
               payroll_advances payroll_expenses staff_payments staff_advances expenses investments].freeze

    def movements
      @movements ||= MoneyMovements.new(range:, sources: MONEY).all
                                   .each_with_object(Hash.new(0.to_d)) { |movement, sums| sums[movement.source] += movement.amount_in + movement.amount_out }
    end

    def purchases = Purchase.active.on(range)

    # The value of the coffee not sold yet at a moment: in the warehouses,
    # in process and on its way to the buyer.
    def stock_value(at)
      lots = CoffeeLots.new(at:)
      lots.totals(lots.lots).value + lots.in_process.sum(0.to_d, &:value) + on_the_way_value(lots, at)
    end

    # What each shipment took, less the share already sold or returned.
    def on_the_way_value(lots, at)
      sold = SaleLine.active.joins(:sale).merge(Sale.active).where(sales: { sold_on: ..at.to_date })
                     .group(:shipment_id).sum("COALESCE(sale_lines.origin_net_weight, sale_lines.net_weight)")
      returned = ShipmentReturn.where(returned_at: ..at).pluck(:shipment_id, :net_weight).to_h
      Shipment.active.where(departed_at: ..at).select(:id, :sold_in_parts, :parts_finished_at).sum(0.to_d) do |shipment|
        next 0 if sold.key?(shipment.id) && (!shipment.sold_in_parts? || shipment.parts_finished_at&.<=(at))

        portions = lots.portions_for(shipment)
        net = portions.sum(0.to_d, &:net)
        gone = sold.fetch(shipment.id, 0).to_d + returned.fetch(shipment.id, 0).to_d
        net.positive? ? (portions.sum(0.to_d, &:value) * [ 1 - (gone / net), 0 ].max).round(2) : 0
      end
    end

    def sales_parts
      with_advance = collections.where(paid_on: range).sum(:amount) - movements.fetch("sale_payments", 0)
      [ money("sale_payments"), part("with_advance", with_advance, [ :sales_sales_path, {} ]) ]
    end

    def coffee_stock_parts
      [ part("coffee_stock", stock_after - stock_before, [ :sales_stock_path, {} ]),
        part("receivable", receivable_after - receivable_before, [ :sales_sales_path, { payment_status: "unpaid" } ]) ]
    end

    def collections = SalePayment.joins(:sale).merge(Sale.active)

    def receivable(date)
      Sale.active.where(sold_on: ..date).sum("COALESCE(sales.buyer_total, sales.total)") - collections.where(paid_on: ..date).sum(:amount)
    end

    def collected(column)
      LoanPayment.where(paid_on: range).group(:payment_method).sum(column).then do |sums|
        { "in_money" => sums.slice(*LoanPayment::PAYMENT_METHODS).values.sum(0.to_d),
          "with_coffee" => sums.fetch(LoanPayment::COFFEE, 0), "by_payroll" => sums.fetch(LoanPayment::PAYROLL, 0) }
      end.map { |key, amount| part(key, amount, [ :reports_report_path, { id: "loan_payments", period: "custom", **dates } ]) }
    end

    def loan_principal_parts = collected(:principal_amount)
    def loan_interest_parts = collected(:interest_amount)
    def supply_sales_parts = [ money("supply_sales") ]
    def other_incomes_parts = [ money("other_incomes") ]
    def owner_loans_parts = [ money("owner_loans") ]

    def purchases_parts = [ part("purchases", purchases.sum(:total), [ :trading_purchases_path, dates ]) ]
    def hauler_commissions_parts = [ part("hauler_commissions", purchases.sum(:hauler_commission), [ :trading_haulers_path, {} ]) ]
    def processing_parts = [ money("processing_costs") ]
    def shipping_parts = [ money("shipment_costs"), money("trip_payments") ]
    def loans_parts = [ money("loans") ]
    def farm_expenses_parts = [ money("payroll_expenses") ]
    def staff_parts = [ money("staff_payments"), money("staff_advances") ]
    def expenses_parts = [ money("expenses") ]
    def investments_parts = [ money("investments") ]

    # The pay whole: what was handed over, its advances and what it paid of loans.
    def farm_payrolls_parts
      withheld = PayrollPayment.where(paid_on: range).sum(:loans_total)
      [ money("payroll_payments"), money("payroll_advances"), part("payroll_loans", withheld, [ :farms_payrolls_path, {} ]) ]
    end

    def owner_interest_parts = [ owner_paid(:interest_amount) ]
    def owner_principal_parts = [ owner_paid(:principal_amount) ]

    def owner_paid(column)
      part("owner_loan_payments", OwnerLoanPayment.where(paid_on: range).sum(column),
           [ :finance_movements_path, { source: "owner_loan_payments", **dates } ])
    end
end
