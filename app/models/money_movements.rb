# Every peso that came into or went out of the business, from every module
# (Control financiero, Fernando, 2026-10-23: «se ven juntas, sin
# duplicar»): each is registered once, where it happens, and read here.
#
#   out  payments to producers on invoices, payments to haulers, cash lent,
#        payroll payments and advances, payroll expenses, expenses and investments, the
#        Planilla interna's payments and advances, and processing costs
#   in   loan payments in cash, transfer, check or coffee, collections of coffee
#        sales (not the ones «con anticipo»: that money came in with the
#        buyer's advance), buyers' advances, supplies sold apart and other
#        income
#   both transfers between accounts: out of one, into the other (the
#        business's totals leave them out: the money stays home)
#
# Loan payments from a payroll move no money: not here. With coffee, they
# enter the loans' account (Fernando, 2026-11-20).
# Each movement says its account (nil when it was registered without one)
# and its moment: its date at the hour it was registered (Fernando,
# 2026-10-25: «fechas con hora»), newest last.
class MoneyMovements
  SOURCES = %w[invoices hauler_payments loans loan_payments payroll_payments payroll_advances payroll_expenses
               sale_payments buyer_advances buyer_advance_refunds supply_sales processing_costs shipment_costs trip_payments expenses investments staff_payments staff_advances other_incomes owner_loans owner_loan_payments transfers cash_counts].freeze
  # Which submodule each source's records belong to (who may read it).
  MODULES = {
    "invoices" => "trading.invoices", "hauler_payments" => "trading.haulers", "loans" => "loans.loans", "loan_payments" => "loans.loans",
    "payroll_payments" => "farms.payrolls", "payroll_advances" => "farms.payrolls", "payroll_expenses" => "farms.payrolls", "sale_payments" => "sales.sales",
    "buyer_advances" => "sales.buyers", "buyer_advance_refunds" => "sales.buyers", "supply_sales" => "sales.supplies", "processing_costs" => "sales.coffee_conversions",
    "shipment_costs" => "sales.shipments", "trip_payments" => "sales.shipments",
    "expenses" => "finance.expenses", "investments" => "finance.investments", "staff_payments" => "finance.staff",
    "staff_advances" => "finance.staff", "other_incomes" => "finance.incomes",
    "owner_loans" => "finance.owner_loans", "owner_loan_payments" => "finance.owner_loans", "transfers" => "finance.accounts",
    "cash_counts" => "finance.accounts"
  }.freeze
  NAME = "people.first_names || ' ' || people.last_names".freeze

  Movement = Data.define(:id, :date, :source, :description, :person, :payment_method, :amount_in, :amount_out,
                         :route, :account_id, :category, :account_name, :at) do
    def net = amount_in - amount_out
    def direction = amount_in.positive? ? "in" : "out"
    def transfer? = source == "transfers"
    def key = "#{source}-#{id}-#{direction}"
  end

  # The sources a user may read (all of them without a user).
  def self.sources_for(user)
    return SOURCES if user.nil?

    SOURCES.select { |source| user.can?(MODULES.fetch(source), :read) }
  end

  # range: dates (open ends allowed; nil for all). account: an account id,
  # :none (without an account) or nil (any). owner: a user who sees only
  # what they registered (OwnedRecord, Fernando, 2026-11-13); an account's
  # statement is of the whole business and goes without one.
  def initialize(range: nil, account: nil, sources: SOURCES, owner: nil)
    @range = range
    @account = account
    @sources = sources
    @owner = owner
  end

  def all
    @all ||= begin
      names = MoneyAccount.pluck(:id, :name).to_h
      @sources.flat_map { |source| send(source) }
              .map { |movement| movement.account_id ? movement.with(account_name: names[movement.account_id]) : movement }
              .sort_by { |movement| [ movement.at, movement.source, movement.id ] }
    end
  end

  private
    def method_label(model, method) = method && model.human_attribute_name("payment_method/#{method}")

    def movement(created_at:, **attributes)
      Movement.new(person: nil, payment_method: nil, amount_in: 0.to_d, amount_out: 0.to_d, route: nil, category: nil, account_name: nil,
                   at: moment(attributes.fetch(:date), created_at), **attributes)
    end

    # The movement's date at the hour it was registered, in Tegucigalpa time.
    def moment(date, created_at)
      time = created_at.in_time_zone
      date.in_time_zone.change(hour: time.hour, min: time.min, sec: time.sec)
    end

    # A relation narrowed to the dates and the account.
    def narrowed(relation, date, account_column)
      relation = relation.where(relation.klass.table_name => { created_by_id: @owner.id }) if @owner && OwnedRecord.restricted?(@owner)
      relation = relation.where(date => @range) if @range
      case @account
      when nil then relation
      when :none then relation.where(account_column => nil)
      else relation.where(account_column => @account)
      end
    end

    def invoices
      narrowed(InvoicePayment.joins(invoice: { producer: :person }), "invoice_payments.paid_on", "invoice_payments.money_account_id")
        .pluck("invoice_payments.id", "invoice_payments.paid_on", "invoices.number", "invoice_payments.payment_method", Arel.sql(NAME),
               "invoice_payments.amount", "invoices.id", "invoice_payments.money_account_id", "invoice_payments.created_at")
        .map do |id, date, number, method, name, amount, invoice_id, account_id, created_at|
          movement(id:, date:, created_at:, source: "invoices", description: I18n.t("money_movements.invoice", number: format("%04d", number)),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :trading_invoice_path, invoice_id ])
        end
    end

    def hauler_payments
      narrowed(HaulerPayment.joins(hauler: :person), "hauler_payments.paid_on", "hauler_payments.money_account_id")
        .pluck("hauler_payments.id", "hauler_payments.paid_on", "hauler_payments.payment_method", Arel.sql(NAME),
               "hauler_payments.amount", "hauler_payments.hauler_id", "hauler_payments.money_account_id", "hauler_payments.created_at")
        .map do |id, date, method, name, amount, hauler_id, account_id, created_at|
          movement(id:, date:, created_at:, source: "hauler_payments", description: I18n.t("money_movements.hauler_payment", number: format("%04d", id)),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :trading_hauler_payment_path, hauler_id, id ])
        end
    end

    def loans
      narrowed(Loan.where("loans.cash_amount > 0").where(outside_cash: false).joins(:person), "loans.disbursed_on", "loans.money_account_id")
        .pluck("loans.id", "loans.disbursed_on", "loans.cash_amount", Arel.sql(NAME), "loans.money_account_id", "loans.created_at")
        .map do |id, date, amount, name, account_id, created_at|
          movement(id:, date:, created_at:, source: "loans", description: I18n.t("money_movements.loan", number: id), person: name,
                   amount_out: amount, account_id:, route: [ :loans_loan_path, id ])
        end
    end

    def loan_payments
      narrowed(LoanPayment.where(payment_method: LoanPayment::IN_ACCOUNT).joins(loan: :person), "loan_payments.paid_on",
               "loan_payments.money_account_id")
        .pluck("loan_payments.id", "loan_payments.loan_id", "loan_payments.paid_on", "loan_payments.amount", "loan_payments.payment_method",
               Arel.sql(NAME), "loan_payments.money_account_id", "loan_payments.created_at")
        .map do |id, loan_id, date, amount, method, name, account_id, created_at|
          movement(id:, date:, created_at:, source: "loan_payments", description: I18n.t("money_movements.loan_payment", number: format("%04d", id), loan: loan_id),
                   person: name, payment_method: method_label(LoanPayment, method), amount_in: amount, account_id:,
                   route: [ :loans_loan_payment_path, loan_id, id ])
        end
    end

    def payroll_payments
      narrowed(PayrollPayment.joins(payroll: :farm), "payroll_payments.paid_on", "payroll_payments.money_account_id")
        .pluck("payroll_payments.id", "payroll_payments.payroll_id", "payroll_payments.paid_on", "payroll_payments.net_total", "payrolls.name",
               "farms.name", "payroll_payments.period_starts_on", "payroll_payments.period_ends_on", "payroll_payments.money_account_id", "payroll_payments.created_at")
        .map do |id, payroll_id, date, amount, payroll, farm, from, to, account_id, created_at|
          period = I18n.t("farms.period", from: I18n.l(from, format: :short), to: I18n.l(to, format: :short))
          movement(id:, date:, created_at:, source: "payroll_payments", description: I18n.t("money_movements.payroll_payment", payroll:, farm:, period:),
                   amount_out: amount, account_id:, route: [ :farms_payroll_payment_path, payroll_id, id ])
        end
    end

    # Advances of the farms' payrolls (plan maestro 2.1): out on their day;
    # the payment takes out only the rest.
    def payroll_advances
      narrowed(PayrollAdvance.joins(member: :person, payroll: :farm), "payroll_advances.given_on", "payroll_advances.money_account_id")
        .pluck("payroll_advances.id", "payroll_advances.payroll_id", "payroll_advances.given_on", "payroll_advances.amount",
               "payroll_advances.payment_method", Arel.sql(NAME), "payrolls.name", "farms.name", "payroll_advances.money_account_id",
               "payroll_advances.created_at")
        .map do |id, payroll_id, date, amount, method, name, payroll, farm, account_id, created_at|
          movement(id:, date:, created_at:, source: "payroll_advances",
                   description: I18n.t("money_movements.payroll_advance", number: format("%04d", id), payroll:, farm:),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :farms_payroll_advance_path, payroll_id, id ])
        end
    end

    def payroll_expenses
      narrowed(PayrollExpense.joins(:category, payroll: :farm).left_joins(category: :parent), "payroll_expenses.spent_on", "payroll_expenses.money_account_id")
        .pluck("payroll_expenses.id", "payroll_expenses.spent_on", "payroll_expenses.amount", "payroll_expenses.description",
               Arel.sql(ExpenseCategory::FULL_NAME_SQL), "farms.name", "payroll_expenses.payroll_id", "payroll_expenses.money_account_id", "payroll_expenses.created_at")
        .map do |id, date, amount, description, category, farm, payroll_id, account_id, created_at|
          movement(id:, date:, created_at:, source: "payroll_expenses", description: I18n.t("money_movements.payroll_expense", description:, farm:),
                   category:, amount_out: amount, account_id:, route: [ :farms_payroll_path, payroll_id, { tab: "expenses" } ])
        end
    end

    def sale_payments
      narrowed(SalePayment.in_money.joins(sale: :buyer).merge(Sale.active), "sale_payments.paid_on", "sale_payments.money_account_id")
        .pluck("sale_payments.id", "sale_payments.paid_on", "sales.number", "sale_payments.payment_method", "buyers.name",
               "sale_payments.amount", "sales.id", "sale_payments.money_account_id", "sale_payments.created_at")
        .map do |id, date, number, method, name, amount, sale_id, account_id, created_at|
          movement(id:, date:, created_at:, source: "sale_payments", description: I18n.t("money_movements.sale_payment", number: format("%04d", number)),
                   person: name, payment_method: method_label(Invoice, method), amount_in: amount, account_id:,
                   route: [ :sales_sale_payment_path, sale_id, id ])
        end
    end

    def buyer_advances
      narrowed(BuyerAdvance.joins(:buyer), "buyer_advances.received_on", "buyer_advances.money_account_id")
        .pluck("buyer_advances.id", "buyer_advances.buyer_id", "buyer_advances.received_on", "buyer_advances.amount", "buyer_advances.payment_method",
               "buyers.name", "buyer_advances.money_account_id", "buyer_advances.created_at")
        .map do |id, buyer_id, date, amount, method, name, account_id, created_at|
          movement(id:, date:, created_at:, source: "buyer_advances", description: I18n.t("money_movements.buyer_advance", number: format("%04d", id)),
                   person: name, payment_method: method_label(Invoice, method), amount_in: amount, account_id:,
                   route: [ :sales_buyer_buyer_advance_path, buyer_id, id ])
        end
    end

    # Advances given back in money (Fernando, 2026-11-16).
    def buyer_advance_refunds
      narrowed(BuyerAdvanceRefund.joins(buyer_advance: :buyer), "buyer_advance_refunds.refunded_on", "buyer_advance_refunds.money_account_id")
        .pluck("buyer_advance_refunds.id", "buyer_advance_refunds.buyer_advance_id", "buyer_advances.buyer_id", "buyer_advance_refunds.refunded_on",
               "buyer_advance_refunds.amount", "buyer_advance_refunds.payment_method", "buyers.name", "buyer_advance_refunds.money_account_id",
               "buyer_advance_refunds.created_at")
        .map do |id, advance_id, buyer_id, date, amount, method, name, account_id, created_at|
          movement(id:, date:, created_at:, source: "buyer_advance_refunds",
                   description: I18n.t("money_movements.buyer_advance_refund", number: format("%04d", advance_id)),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :sales_buyer_buyer_advance_path, buyer_id, advance_id ])
        end
    end

    def processing_costs
      narrowed(ProcessingCost.joins(:coffee_conversion), "processing_costs.paid_on", "processing_costs.money_account_id")
        .pluck("processing_costs.id", "processing_costs.paid_on", "processing_costs.payment_method", "processing_costs.concept",
               "processing_costs.description", "processing_costs.amount", "coffee_conversions.id", "coffee_conversions.number",
               "processing_costs.money_account_id", "processing_costs.created_at")
        .map do |id, date, method, concept, description, amount, conversion_id, number, account_id, created_at|
          concept_label = [ ProcessingCost.human_attribute_name("concept/#{concept}"), description ].compact.join(" · ")
          movement(id:, date:, created_at:, source: "processing_costs",
                   description: I18n.t("money_movements.processing_cost", concept: concept_label, number: format("%04d", number)),
                   payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :sales_coffee_conversion_path, conversion_id ])
        end
    end

    # Costs registered from a shipment (Fernando, 2026-11-12).
    def shipment_costs
      narrowed(ShipmentCost.joins(:shipment), "shipment_costs.paid_on", "shipment_costs.money_account_id")
        .pluck("shipment_costs.id", "shipment_costs.paid_on", "shipment_costs.payment_method", "shipment_costs.concept",
               "shipment_costs.description", "shipment_costs.amount", "shipments.id", "shipments.number",
               "shipment_costs.money_account_id", "shipment_costs.created_at")
        .map do |id, date, method, concept, description, amount, shipment_id, number, account_id, created_at|
          concept_label = [ ShipmentCost.human_attribute_name("concept/#{concept}"), description ].compact.join(" · ")
          movement(id:, date:, created_at:, source: "shipment_costs",
                   description: I18n.t("money_movements.shipment_cost", concept: concept_label, number: format("%04d", number)),
                   payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :sales_shipment_path, shipment_id ])
        end
    end

    # The carrier's trip, paid the day the shipment left (client, 2026-12-21).
    def trip_payments
      narrowed(Shipment.active.where.not(trip_paid_on: nil).left_joins(:carrier), "shipments.trip_paid_on", "shipments.trip_money_account_id")
        .pluck("shipments.id", "shipments.trip_paid_on", "shipments.trip_payment_method", "shipments.number", "carriers.name",
               "shipments.trip_price", "shipments.trip_money_account_id", "shipments.created_at")
        .map do |id, date, method, number, carrier, amount, account_id, created_at|
          movement(id:, date:, created_at:, source: "trip_payments", person: carrier,
                   description: I18n.t("money_movements.trip_payment", number: format("%04d", number)),
                   payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :sales_shipment_path, id ])
        end
    end

    def expenses = spending("expense")
    def investments = spending("investment")

    def spending(kind)
      narrowed(Expense.where(kind:).joins(:category).left_joins(category: :parent), "expenses.spent_on", "expenses.money_account_id")
        .pluck("expenses.id", "expenses.spent_on", "expenses.description", "expenses.payee", "expenses.payment_method", "expenses.amount",
               Arel.sql("CONCAT_WS(' › ', parents_finance_categories.name, finance_categories.name)"), "expenses.money_account_id", "expenses.created_at")
        .map do |id, date, description, payee, method, amount, category, account_id, created_at|
          movement(id:, date:, created_at:, source: kind == "expense" ? "expenses" : "investments", description:, person: payee,
                   payment_method: method_label(Invoice, method), amount_out: amount, account_id:, category:,
                   route: [ kind == "expense" ? :finance_expense_path : :finance_investment_path, id ])
        end
    end

    # What left the account when paying a period: the net (its advances
    # left when they were given).
    def staff_payments
      narrowed(StaffPayment.joins(member: :person).joins(:role), "staff_payments.paid_on", "staff_payments.money_account_id")
        .pluck("staff_payments.id", "staff_payments.staff_member_id", "staff_payments.paid_on", "staff_payments.net_total", "staff_payments.payment_method",
               Arel.sql(NAME), "staff_roles.name", "staff_payments.period_starts_on", "staff_payments.period_ends_on",
               "staff_payments.money_account_id", "staff_payments.created_at")
        .map do |id, member_id, date, amount, method, name, role, from, to, account_id, created_at|
          period = "#{I18n.l(from, format: :short)} – #{I18n.l(to, format: :short)}"
          movement(id:, date:, created_at:, source: "staff_payments",
                   description: I18n.t("money_movements.staff_payment", number: format("%04d", id), role:, period:),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :finance_staff_member_staff_payment_path, member_id, id ])
        end
    end

    def staff_advances
      narrowed(StaffAdvance.joins(member: :person), "staff_advances.given_on", "staff_advances.money_account_id")
        .pluck("staff_advances.id", "staff_advances.staff_member_id", "staff_advances.given_on", "staff_advances.amount",
               "staff_advances.payment_method", Arel.sql(NAME), "staff_advances.money_account_id", "staff_advances.created_at")
        .map do |id, member_id, date, amount, method, name, account_id, created_at|
          movement(id:, date:, created_at:, source: "staff_advances", description: I18n.t("money_movements.staff_advance", number: format("%04d", id)),
                   person: name, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :finance_staff_member_path, member_id ])
        end
    end

    # Supplies sold apart (Fernando, 2026-11-14).
    def supply_sales
      supplies = "(SELECT STRING_AGG(supplies.name, ', ' ORDER BY supply_exit_lines.id) FROM supply_exit_lines " \
                 "JOIN supplies ON supplies.id = supply_exit_lines.supply_id WHERE supply_exit_lines.supply_exit_id = supply_exits.id)"
      narrowed(SupplyExit.sales.joins(:person), "supply_exits.exited_on", "supply_exits.money_account_id")
        .pluck("supply_exits.id", "supply_exits.exited_on", Arel.sql(supplies), "supply_exits.payment_method", Arel.sql(NAME),
               "supply_exits.amount", "supply_exits.money_account_id", "supply_exits.created_at")
        .map do |id, date, supply, method, name, amount, account_id, created_at|
          movement(id:, date:, created_at:, source: "supply_sales", description: I18n.t("money_movements.supply_sale", supply:),
                   person: name, payment_method: method_label(Invoice, method), amount_in: amount, account_id:,
                   route: [ :sales_supply_exit_path, id ])
        end
    end

    # The owners' loans (Fernando, 2026-11-15): with an account, the money
    # came into it and each payment went out of its own.
    def owner_loans
      narrowed(OwnerLoan.all, "owner_loans.disbursed_on", "owner_loans.money_account_id")
        .pluck(:id, :disbursed_on, :lender_name, :owner_name, :principal, :money_account_id, :created_at)
        .map do |id, date, lender, owner, amount, account_id, created_at|
          movement(id:, date:, created_at:, source: "owner_loans", description: I18n.t("money_movements.owner_loan", lender:), person: owner,
                   amount_in: amount, account_id:, route: [ :finance_owner_loan_path, id ])
        end
    end

    def owner_loan_payments
      narrowed(OwnerLoanPayment.joins(:owner_loan), "owner_loan_payments.paid_on", "owner_loan_payments.money_account_id")
        .pluck("owner_loan_payments.id", "owner_loan_payments.owner_loan_id", "owner_loan_payments.paid_on", "owner_loan_payments.amount",
               "owner_loan_payments.payment_method", "owner_loans.lender_name", "owner_loans.owner_name", "owner_loan_payments.money_account_id",
               "owner_loan_payments.created_at")
        .map do |id, loan_id, date, amount, method, lender, owner, account_id, created_at|
          movement(id:, date:, created_at:, source: "owner_loan_payments", description: I18n.t("money_movements.owner_loan_payment", lender:),
                   person: owner, payment_method: method_label(Invoice, method), amount_out: amount, account_id:,
                   route: [ :finance_owner_loan_path, loan_id ])
        end
    end

    def other_incomes
      narrowed(OtherIncome.all, "other_incomes.received_on", "other_incomes.money_account_id")
        .pluck(:id, :received_on, :concept, :payment_method, :amount, :money_account_id, :created_at)
        .map do |id, date, concept, method, amount, account_id, created_at|
          movement(id:, date:, created_at:, source: "other_incomes", description: concept, payment_method: method_label(Invoice, method),
                   amount_in: amount, account_id:, route: [ :finance_money_account_path, account_id ])
        end
    end

    # What a count found over (in) or short (out), Fernando 2026-11-20.
    def cash_counts
      narrowed(CashCount.where.not(adjustment: 0), "cash_counts.counted_on", "cash_counts.money_account_id")
        .pluck(:id, :counted_on, :adjustment, :money_account_id, :created_at)
        .map do |id, date, adjustment, account_id, created_at|
          movement(id:, date:, created_at:, source: "cash_counts", description: I18n.t("money_movements.cash_count"),
                   amount_in: [ adjustment, 0 ].max, amount_out: [ -adjustment, 0 ].max, account_id:, route: [ :finance_money_account_path, account_id ])
        end
    end

    # Two movements each: out of one account, into the other. With an
    # account chosen, only its side.
    def transfers
      relation = AccountTransfer.joins("JOIN money_accounts origin ON origin.id = account_transfers.from_account_id")
                                .joins("JOIN money_accounts destination ON destination.id = account_transfers.to_account_id")
      relation = relation.where(transferred_on: @range) if @range
      return [] if @account == :none

      relation.pluck("account_transfers.id", "account_transfers.transferred_on", "account_transfers.amount", "account_transfers.from_account_id",
                     "account_transfers.to_account_id", "origin.name", "destination.name", "account_transfers.created_at")
              .flat_map do |id, date, amount, from_id, to_id, from_name, to_name, created_at|
                description = I18n.t("money_movements.transfer", from: from_name, to: to_name)
                [ (movement(id:, date:, created_at:, source: "transfers", description:, amount_out: amount, account_id: from_id,
                            route: [ :finance_money_account_path, from_id ]) if @account.nil? || @account == from_id),
                  (movement(id:, date:, created_at:, source: "transfers", description:, amount_in: amount, account_id: to_id,
                            route: [ :finance_money_account_path, to_id ]) if @account.nil? || @account == to_id) ].compact
              end
    end
end
