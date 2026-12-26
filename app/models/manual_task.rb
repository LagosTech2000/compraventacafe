# A task of the manual (Manual): something done from start to end, with an
# example whose data is made up. Here is where it belongs, what it needs,
# the screen it starts on and the guides that go deeper; its text is in
# es.yml (manual.tasks.<key>):
#
#   title, summary, story, before    what it is and what to have at hand
#   data      [ [ field, value ] ]   what the example types
#   steps     [ text ]
#   sums      [ [ what, how, result ] ]   the example's figures, checked
#             against the code in spec/models/manual_task_spec.rb
#   done      [ text ]               how it looks when it went well
#   problems  [ text ]               what to do when something goes wrong
class ManualTask
  Entry = Data.define(:key, :section, :needs, :route, :guides)

  CATALOG = [
    Entry.new("purchase_and_pay", "trading", { "trading.purchases" => :create, "trading.invoices" => :create }, :new_trading_purchase_path,
              %w[screens.trading.purchases.form processes.purchase_lifecycle]),
    Entry.new("damaged_coffee", "trading", { "trading.purchases" => :create }, :new_trading_purchase_path, %w[screens.trading.purchases.form]),
    Entry.new("cherry_by_weighings", "trading", { "trading.purchases" => :create }, :new_trading_purchase_path, %w[screens.trading.purchases.form]),
    Entry.new("price_when_invoicing", "trading", { "trading.purchases" => :create, "trading.invoices" => :create }, :new_trading_invoice_path,
              %w[screens.trading.invoices.form screens.trading.invoices.show]),
    Entry.new("invoice_in_parts", "trading", { "trading.invoices" => :update }, :trading_invoices_path,
              %w[processes.invoice_payments screens.trading.invoice_payments.form]),
    Entry.new("loan_with_coffee", "trading", { "loans.loans" => :create, "loans.coffee_collection" => :read, "trading.purchases" => :read }, :loans_coffee_collection_path,
              %w[processes.coffee_payment screens.trading.loan_settlements.form]),
    Entry.new("hauler_payment", "trading", { "trading.haulers" => :update }, :trading_haulers_path,
              %w[processes.hauler_commission screens.trading.hauler_payments.form]),
    Entry.new("fix_a_purchase", "trading", { "trading.purchases" => :update }, :trading_purchases_path,
              %w[screens.trading.purchases.show screens.trading.invoice_voids.form]),
    Entry.new("trading_day_close", "trading", { "trading.daily_close" => :read }, :trading_daily_close_path, %w[screens.trading.daily_closes.show]),
    Entry.new("retention_receipt", "trading", { "trading.producers" => :create }, :trading_producers_path,
              %w[screens.trading.retention_receipts.form screens.trading.retention_receipts.show]),
    Entry.new("cash_loan", "loans", { "loans.loans" => :create }, :new_loans_loan_path,
              %w[screens.loans.loans.form processes.loan_interest]),
    Entry.new("supplies_loan", "loans", { "loans.loans" => :create }, :new_loans_loan_path,
              %w[screens.loans.loans.form screens.loans.loans.show]),
    Entry.new("loan_payment", "loans", { "loans.loans" => :create }, :loans_loans_path,
              %w[screens.loans.payments.form processes.loan_interest]),
    Entry.new("settle_loan", "loans", { "loans.loans" => :create }, :loans_loans_path,
              %w[screens.loans.loans.show processes.payer_score]),
    Entry.new("collect_loans", "loans", { "loans.collection_calendar" => :read }, :loans_collection_calendar_path,
              %w[screens.loans.collection_calendars.show screens.loans.portfolios.show screens.loans.coffee_collections.show]),
    Entry.new("simulate_loan", "loans", { "loans.simulation" => :read }, :loans_simulation_path,
              %w[screens.loans.simulations.show processes.loan_interest]),
    Entry.new("fix_a_loan", "loans", { "loans.loans" => :update }, :loans_loans_path,
              %w[screens.loans.loans.show]),
    Entry.new("daily_payroll", "farms", { "farms.payrolls" => :create }, :new_farms_payroll_path,
              %w[screens.farms.payrolls.form screens.farms.members.form]),
    Entry.new("attendance_and_pay", "farms", { "farms.payrolls" => :create }, :farms_payrolls_path,
              %w[screens.farms.timesheets.show processes.payroll_payment]),
    Entry.new("payroll_deductions", "farms", { "farms.payrolls" => :create, "loans.loans" => :create }, :farms_payrolls_path,
              %w[screens.farms.advances.form processes.payroll_loans]),
    Entry.new("harvest_payroll", "farms", { "farms.payrolls" => :create }, :farms_payrolls_path,
              %w[processes.harvest screens.farms.timesheets.show]),
    Entry.new("task_payroll", "farms", { "farms.payrolls" => :create }, :farms_payrolls_path,
              %w[screens.farms.tasks.form]),
    Entry.new("two_roles", "farms", { "farms.payrolls" => :create }, :farms_payrolls_path,
              %w[processes.payroll_several_roles]),
    Entry.new("fix_a_paid_period", "farms", { "farms.payrolls" => :destroy }, :farms_payrolls_path,
              %w[screens.farms.payments.show]),
    Entry.new("dispatch_truck", "sales", { "sales.shipments" => :create }, :new_sales_shipment_path,
              %w[screens.sales.shipments.form processes.sales_flow]),
    Entry.new("weigh_and_sell", "sales", { "sales.shipments" => :update, "sales.sales" => :create }, :sales_shipments_path,
              %w[screens.sales.arrivals.form screens.sales.sales.form]),
    Entry.new("collect_sale", "sales", { "sales.sales" => :update }, :sales_sales_path,
              %w[screens.sales.sale_payments.form screens.sales.sales.show]),
    Entry.new("split_truck", "sales", { "sales.shipments" => :update, "sales.sales" => :create }, :sales_shipments_path,
              %w[screens.sales.shipment_splits.form]),
    Entry.new("buyer_advance", "sales", { "sales.buyers" => :update, "sales.sales" => :update }, :sales_buyer_advances_path,
              %w[screens.sales.buyer_advances.form screens.sales.buyer_advance_sales.form]),
    Entry.new("buyer_settlement", "sales", { "sales.sales" => :update }, :sales_sales_path,
              %w[screens.sales.sale_settlements.form]),
    Entry.new("shipment_expenses", "sales", { "sales.shipments" => :create }, :sales_shipments_path,
              %w[screens.sales.shipment_costs.form]),
    Entry.new("fix_a_sale", "sales", { "sales.sales" => :destroy, "sales.shipments" => :update }, :sales_sales_path,
              %w[screens.sales.sales.show screens.sales.shipments.show]),
    Entry.new("process_coffee", "sales", { "sales.coffee_conversions" => :create }, :sales_coffee_conversions_path,
              %w[processes.coffee_conversion screens.sales.conversion_results.form screens.sales.processing_costs.form]),
    Entry.new("count_warehouse", "sales", { "sales.stock" => :create }, :new_sales_stock_count_path,
              %w[screens.sales.stock_counts.form processes.coffee_lots]),
    Entry.new("transfer_coffee", "sales", { "sales.stock" => :create }, :new_sales_warehouse_transfer_path,
              %w[screens.sales.warehouse_transfers.form]),
    Entry.new("reconcile_coffee_day", "sales", { "sales.stock" => :read }, :sales_stock_reconciliation_path,
              %w[screens.sales.stock_reconciliations.show screens.sales.stocks.show]),
    Entry.new("supply_entry", "sales", { "sales.supplies" => :create }, :new_sales_supply_entry_path,
              %w[screens.sales.supply_entries.form]),
    Entry.new("dispatch_fuel", "sales", { "sales.supplies" => :create }, :new_sales_fuel_dispatches_path,
              %w[screens.sales.fuel_dispatches.form]),
    Entry.new("record_expense", "finance", { "finance.expenses" => :create }, :new_finance_expense_path,
              %w[screens.finance.expenses.form]),
    Entry.new("move_money", "finance", { "finance.incomes" => :create, "finance.accounts" => :create }, :finance_root_path,
              %w[screens.finance.other_incomes.form screens.finance.account_transfers.form]),
    Entry.new("count_cash", "finance", { "finance.accounts" => :create }, :finance_money_accounts_path,
              %w[screens.finance.cash_counts.form]),
    Entry.new("assign_accounts", "finance", { "finance.consolidation" => :update }, :finance_consolidation_path,
              %w[screens.finance.consolidations.show]),
    Entry.new("plan_budget", "finance", { "finance.budget" => :update }, :finance_budget_path,
              %w[screens.finance.budgets.show]),
    Entry.new("staff_payday", "finance", { "finance.staff" => :create }, :finance_staff_members_path,
              %w[processes.staff_payroll screens.finance.staff_payments.form]),
    Entry.new("read_profit", "finance", { admin: true }, :finance_profit_path,
              %w[screens.finance.profits.show]),
    Entry.new("purchases_report", "reports", { "reports.reports" => :read, "trading.purchases" => :read }, :reports_root_path,
              %w[screens.reports.reports.show]),
    Entry.new("save_a_report", "reports", { "reports.reports" => :read, "sales.sales" => :read }, :reports_root_path,
              %w[processes.saved_reports]),
    Entry.new("money_report", "reports", { "reports.reports" => :read, "trading" => :read, "loans" => :read, "farms" => :read }, :reports_root_path,
              %w[screens.reports.reports.show])
  ].freeze

  attr_reader :entry

  delegate :key, :section, :route, to: :entry

  def self.all = CATALOG.map { new(it) }

  def initialize(entry)
    @entry = entry
    @content = I18n.t("manual.tasks.#{entry.key}", raise: true)
  end

  # «admin: true» in the needs: only administrators (Utilidad).
  def for?(user)
    entry.needs.all? { |permission, action| permission == :admin ? user.admin? : user.can?(permission, action) }
  end

  def to_param = key
  def title = @content.fetch(:title)
  def summary = @content.fetch(:summary)
  def story = @content.fetch(:story)
  def steps = @content.fetch(:steps)
  def before = Array(@content[:before])
  def data = Array(@content[:data])
  def sums = Array(@content[:sums])
  def done = Array(@content[:done])
  def problems = Array(@content[:problems])
  def guides = entry.guides.map { HelpGuide.new("help_guides.#{it}") }

  def text = [ title, summary, story, before, data, steps, sums, done, problems ].flatten.join(" ")

  # As one more guide for the Asistente de IA (Assistant::Knowledge).
  def as_guide
    { title:, summary: "#{summary} #{I18n.t("manual.made_up")} #{story}",
      steps:, formulas: (data.map { it.join(": ") } + sums.map { |what, how, result| "#{what}: #{how} = #{result}" }), tips: done + problems }
  end
end
