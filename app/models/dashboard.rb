# What the home page shows a user: the business at a glance, what needs
# attention, what happened lately and the usual actions, only for the
# modules the user can read. Every figure comes from the records (the same
# scopes and summaries the modules use); nothing is estimated.
class Dashboard
  Figure = Data.define(:key, :value, :hint, :path)
  Pending = Data.define(:key, :count, :amount, :path)
  Activity = Data.define(:at, :kind, :title, :detail, :path)

  # It scrolls inside its panel: more than fit is fine.
  ACTIVITY_SIZE = 15

  attr_reader :user, :today

  def initialize(user, today: Time.zone.today)
    @user = user
    @today = today
  end

  # A module ("trading": any of its tabs) or a submodule ("trading.invoices").
  def can?(permission_key) = user.can?(permission_key, :read)
  def season = Season.for(today)

  def modules = AppModule::KEYS.select { |key| can?(key) }

  # --- Figures ---------------------------------------------------------------

  def today_summary = @today_summary ||= DailyClose.new(today)
  def season_summary = @season_summary ||= PurchaseSummary.new(Purchase.visible_to(user).active.in_season(season))

  def open_loans
    @open_loans ||= Loan.visible_to(user).unpaid.includes(:person, :payments, :supply_items).to_a
  end

  def loans_owed = @loans_owed ||= open_loans.sum { |loan| loan.balance(as_of: today).total_owed }
  def overdue_loans = @overdue_loans ||= open_loans.select { |loan| loan.overdue?(today) }

  # Not late yet, but due within DUE_SOON_DAYS (Fernando, 2026-11-03): from
  # today to that day, the nearest first. The window is pending confirmation.
  DUE_SOON_DAYS = 7
  def due_soon_loans
    @due_soon_loans ||= open_loans.select { |loan| loan.due_on.between?(today, today + DUE_SOON_DAYS) }.sort_by { [ it.due_on, it.id ] }
  end

  # Comercialización: the coffee in stock and what the buyers owe.
  def coffee_stock = @coffee_stock ||= CoffeeStock.new(today)
  def unpaid_sales = @unpaid_sales ||= Sale.visible_to(user).unpaid.includes(:buyer, :payments).to_a
  def sales_owed = unpaid_sales.sum(&:balance_due)

  # Control financiero: where the money is and what went out this month.
  def accounts_balance = @accounts_balance ||= AccountBalance.new(as_of: today).total
  def accounts? = MoneyAccount.active.exists?
  def month_spending = @month_spending ||= Expense.visible_to(user).where(spent_on: today.beginning_of_month..today).sum(:amount)
  def over_budget = @over_budget ||= BudgetSheet.new(season).month_lines(today.beginning_of_month).select(&:over?)

  def active_farms_count = Farm.of_business.active.count
  def running_payrolls = @running_payrolls ||= Payroll.visible_to(user).active(today).includes(:payments).to_a

  # --- What the business owes and is owed (Fernando, 2026-10-25) -----------------
  # Only sums of what each module already keeps, of the modules the user
  # reads; each line opens where it comes from.
  Debt = Data.define(:key, :amount, :path)

  def owed_by_business
    @owed_by_business ||= [
      (Debt.new(:invoices, unpaid_invoices.sum(&:balance_due), [ :trading_invoices_path, { payment_status: "unpaid" } ]) if can?("trading.invoices")),
      (Debt.new(:haulers, haulers_to_pay.sum(&:balance), [ :trading_haulers_path ]) if can?("trading.haulers")),
      (Debt.new(:payrolls, periods_to_pay.sum { |payroll, period| payroll.calculation(period).gross_total }, [ :farms_root_path ]) if can?("farms.payrolls")),
      (Debt.new(:staff, StaffOverview.new(today:).due_amount, [ :finance_staff_sheet_path ]) if can?("finance.staff")),
      (Debt.new(:buyer_advances, buyer_advances_balance, [ :sales_buyers_path ]) if can?("sales.buyers")),
      # Supplies bought on credit (Fernando, 2026-12-17).
      (Debt.new(:supply_credits, SupplyEntry.visible_to(user).credit_owed(today), [ :sales_supply_stock_path ]) if can?("sales.supplies"))
    ].compact.select { it.amount.positive? }
  end

  def owed_to_business
    @owed_to_business ||= [
      (Debt.new(:sales, sales_owed, [ :sales_sales_path, { payment_status: "unpaid" } ]) if can?("sales.sales")),
      (Debt.new(:loans, loans_owed, [ :loans_credit_accounts_path ]) if can?("loans.loans"))
    ].compact.select { it.amount.positive? }
  end

  # Money buyers gave in advance and are still owed in coffee.
  def buyer_advances_balance
    BuyerAdvance.visible_to(user).pending.balance_sum
  end

  # --- Pending work --------------------------------------------------------------

  # Each kind of pending work and the tab it belongs to: it shows only to
  # who reads that tab (Inicio and Tareas pendientes).
  PENDING = {
    uninvoiced: "trading.purchases", unpaid_invoices: "trading.invoices", haulers_to_pay: "trading.haulers",
    shipments_in_transit: "sales.shipments", unsold_shipments: "sales.shipments",
    selling_shipments: "sales.shipments", unpaid_sales: "sales.sales",
    cherry_waiting: "sales.stock", open_conversions: "sales.coffee_conversions", negative_stock: "sales.stock",
    overdue_loans: "loans.loans", due_soon_loans: "loans.loans",
    periods_to_pay: "farms.payrolls", members_without_wage: "farms.payrolls"
  }.freeze
  # «Presupuesto» is hidden (client, 2026-12-18): «over_budget» no longer
  # counts as pending work.

  def pending_kinds = PENDING.select { |_, permission_key| can?(permission_key) }.keys

  def uninvoiced = @uninvoiced ||= PurchaseSummary.new(Purchase.visible_to(user).uninvoiced)
  # Purchases waiting for an invoice, per producer (an invoice groups one
  # producer's purchases): the one waiting longest first.
  # unpriced: those still without a price (client, 2026-12-18), set when invoicing.
  UninvoicedGroup = Data.define(:producer, :purchases_count, :total, :since, :unpriced)

  def uninvoiced_by_producer
    @uninvoiced_by_producer ||= Purchase.visible_to(user).uninvoiced.includes(producer: :person).group_by(&:producer).map do |producer, purchases|
      UninvoicedGroup.new(producer:, purchases_count: purchases.size, total: purchases.sum(&:total),
                          since: purchases.map(&:purchased_at).min, unpriced: purchases.count { !it.priced? })
    end.sort_by(&:since)
  end

  def unpaid_invoices = @unpaid_invoices ||= Invoice.visible_to(user).unpaid.includes(:payments, producer: :person, purchases: :loan_payments).to_a

  # Trucks on their way: their weight at the buyer's is missing.
  def shipments_in_transit = @shipments_in_transit ||= Shipment.visible_to(user).in_transit.includes(:buyer, :active_sale_line).order(:departed_at).to_a
  # Weighed at the buyer's, waiting for a sale.
  def unsold_shipments = @unsold_shipments ||= Shipment.visible_to(user).unsold.includes(:buyer, :active_sale_line).order(:departed_at).to_a
  # Sold in parts with coffee still on the truck (Fernando, 2026-12-19).
  def selling_shipments = @selling_shipments ||= Shipment.visible_to(user).selling.includes(:buyer, :parts, :shipment_return).order(:departed_at).to_a

  # Conversions waiting for their result (Fernando, 2026-10-25): their
  # coffee is out of its state until then. The oldest first.
  def open_conversions = @open_conversions ||= CoffeeConversion.visible_to(user).in_process.order(:weighed_at).to_a
  # Cherry that has waited too long to be processed (CherryAlert), the oldest first.
  def cherry_waiting = @cherry_waiting ||= CherryAlert.new.items.tap { |items| CoffeeLots.preload(items.map(&:lot)) }

  # Coffee states whose stock went below zero: a purchase is missing or a
  # shipment or conversion took the wrong state (Fernando, 2026-10-25).
  def negative_stock = @negative_stock ||= coffee_stock.rows.select { |row| row.stock.negative? || row.gross_stock.negative? }

  # Haulers the business owes commission to, the largest first.
  def haulers_to_pay
    @haulers_to_pay ||= Hauler.with_totals.includes(:person).to_a.select { |hauler| hauler.balance.positive? }.sort_by { -it.balance }
  end

  # Pay periods whose day has come and are not paid, with something to pay.
  def periods_to_pay
    @periods_to_pay ||= Payroll.visible_to(user).unfinished(today).includes(:payments, :farm).flat_map do |payroll|
      payroll.periods_to_pay(today).map { |period| [ payroll, period ] }
    end
  end

  # Active people of running payrolls paid by day with no wage: their days
  # cannot be paid until they get a role or a wage of their own.
  def members_without_wage
    @members_without_wage ||= PayrollMember.active.where(payroll_role_id: nil, daily_wage_override: nil)
                                           .joins(:payroll).merge(Payroll.visible_to(user).unfinished(today)).where(payrolls: { kind: "daily" })
                                           .includes(:person, :payroll).to_a
  end

  # --- Recent activity -----------------------------------------------------------

  # The latest records the user can see, newest first.
  def activity
    @activity ||= begin
      items = []
      items.concat(trading_activity) if can?("trading")
      items.concat(sales_activity) if can?("sales")
      items.concat(loans_activity) if can?("loans.loans")
      items.concat(farms_activity) if can?("farms.payrolls")
      items.concat(finance_activity) if can?("finance")
      items.sort_by { |item| -item.at.to_f }.first(ACTIVITY_SIZE)
    end
  end

  private
    def latest(scope) = scope.order(created_at: :desc).limit(ACTIVITY_SIZE)

    # Each kind only for who reads its tab.
    def trading_activity
      purchase_activity + producer_activity + invoice_activity
    end

    def purchase_activity
      return [] unless can?("trading.purchases")

      latest(Purchase.visible_to(user).active.includes(producer: :person)).map do |purchase|
        Activity.new(at: purchase.created_at, kind: :purchase, title: purchase.producer.full_name,
                     detail: { number: purchase.id, quintals: purchase.quintals, total: purchase.total },
                     path: [ :trading_purchase_path, purchase ])
      end
    end

    def producer_activity
      return [] unless can?("trading.producers")

      latest(Producer.includes(:person)).map do |producer|
        Activity.new(at: producer.created_at, kind: :producer, title: producer.full_name,
                     detail: { kind: producer.human_kind }, path: [ :trading_producer_path, producer ])
      end
    end

    def invoice_activity
      return [] unless can?("trading.invoices")

      latest(Invoice.visible_to(user).active.includes(:payments, producer: :person, purchases: :loan_payments)).map do |invoice|
        Activity.new(at: invoice.created_at, kind: :invoice, title: invoice.producer.full_name,
                     detail: { number: invoice.display_number, status: invoice.human_payment_status, total: invoice.amount_to_pay },
                     path: [ :trading_invoice_path, invoice ])
      end
    end

    def sales_activity
      shipment_activity + sale_activity
    end

    def shipment_activity
      return [] unless can?("sales.shipments")

      latest(Shipment.visible_to(user).active.includes(:buyer)).map do |shipment|
        Activity.new(at: shipment.created_at, kind: :shipment, title: shipment.buyer.name,
                     detail: { number: shipment.display_number, gross: shipment.origin_gross_weight, pounds: shipment.origin_net_weight }, path: [ :sales_shipment_path, shipment ])
      end
    end

    def sale_activity
      return [] unless can?("sales.sales")

      latest(Sale.visible_to(user).active.includes(:buyer)).map do |sale|
        Activity.new(at: sale.created_at, kind: :sale, title: sale.buyer.name,
                     detail: { number: sale.display_number, status: sale.human_payment_status, total: sale.total },
                     path: [ :sales_sale_path, sale ])
      end
    end

    def loans_activity
      latest(Loan.visible_to(user).includes(:person, :supply_items)).map do |loan|
        Activity.new(at: loan.created_at, kind: :loan, title: loan.person.full_name,
                     detail: { number: loan.id, amount: loan.principal }, path: [ :loans_loan_path, loan ])
      end +
        latest(LoanPayment.visible_to(user).includes(loan: :person)).map do |payment|
          Activity.new(at: payment.created_at, kind: :loan_payment, title: payment.loan.person.full_name,
                       detail: { number: payment.loan_id, amount: payment.amount }, path: [ :loans_loan_path, payment.loan ])
        end
    end

    def finance_activity
      latest(ExpensePolicy::Scope.new(user, Expense).resolve.includes(category: :parent)).map do |expense|
        Activity.new(at: expense.created_at, kind: expense.investment? ? :investment : :expense, title: expense.description,
                     detail: { category: expense.category.full_name, amount: expense.amount },
                     path: [ expense.investment? ? :finance_investment_path : :finance_expense_path, expense ])
      end
    end

    def farms_activity
      latest(PayrollPayment.visible_to(user).includes(payroll: :farm)).map do |payment|
        Activity.new(at: payment.created_at, kind: :payroll_payment, title: payment.payroll.name,
                     detail: { farm: payment.payroll.farm.name, amount: payment.net_total },
                     path: [ :farms_payroll_payment_path, payment.payroll, payment ])
      end
    end
end
