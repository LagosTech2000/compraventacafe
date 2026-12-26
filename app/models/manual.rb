# The user manual (Fernando, 2026-12-26: «un manual de usuario con ejemplos
# y todo dentro del sistema»), as one user sees it: only what they may open.
# Two kinds of page, by section (a module, or «start» for what everyone has):
#
# - Tasks (ManualTask): something done from start to end, with a worked
#   example. Their text lives in es.yml under manual.tasks.
# - Guides: the ones of the "?" button (HelpGuide), so both always say the
#   same. PAGES says where each one goes; a spec fails when one is missing.
class Manual
  START = "start".freeze
  SECTIONS = [ START, *AppModule::KEYS ].freeze
  MAX_QUERY = 100
  MAX_RESULTS = 25

  # section => { who opens it => guides }. Who: a permission key, a module
  # alone (any of its submodules), or «:everyone», «:assistant», «:admin»
  # and «:main» (only the main user). A guide: a controller (all its
  # screens), one screen («controller.action») or a process.
  PAGES = {
    "start" => {
      ":everyone" => %w[dashboard pending_work user_settings password_changes coffee_markets fingerprint_matches manuals manual_sections manual_tasks manual_prints],
      ":assistant" => %w[assistants]
    },
    "trading" => {
      "trading" => %w[processes.purchase_lifecycle trading.home],
      "trading.purchases" => %w[trading.purchases],
      "trading.invoices" => %w[trading.invoices trading.invoice_payments processes.invoice_payments],
      "trading.daily_close" => %w[trading.daily_closes],
      "trading.producers" => %w[trading.producers trading.producer_cards trading.idle_producers.index trading.retention_receipts trading.retention_details],
      "trading.haulers" => %w[trading.haulers trading.hauler_payments processes.hauler_commission],
      "trading.zones" => %w[trading.zones],
      ":admin" => %w[trading.invoice_voids trading.retention_receipt_voids]
    },
    "sales" => {
      "sales" => %w[processes.sales_flow sales.home sales.departures],
      "sales.shipments" => %w[sales.shipments sales.arrivals sales.shipment_splits sales.shipment_returns sales.shipment_reasons sales.shipment_costs
                              sales.shipment_expenses sales.shipment_batches sales.coffee_batches sales.coffee_batch_invoices
                              sales.coffee_batch_closings sales.remissions sales.driver_cards],
      "sales.sales" => %w[sales.sales sales.sale_payments sales.sale_settlements sales.buyer_advance_sales],
      "sales.stock" => %w[processes.coffee_lots sales.stocks sales.stock_states sales.stock_counts sales.stock_checks sales.stock_reconciliations
                          sales.stock_squares sales.warehouses sales.warehouse_transfers],
      "sales.coffee_conversions" => %w[processes.coffee_conversion sales.coffee_conversions sales.conversion_results sales.conversion_group_results
                                       sales.processing_costs sales.processing_sites sales.conversion_remissions],
      "sales.daily_close" => %w[sales.daily_closes],
      "sales.buyers" => %w[sales.buyers processes.buyer_advances sales.buyer_advances sales.buyer_advance_refunds],
      "sales.carriers" => %w[sales.carriers],
      "sales.vehicles" => %w[sales.vehicles sales.vehicle_types],
      "sales.supplies" => %w[sales.supply_stocks sales.supplies sales.supply_entries sales.supply_exits sales.supply_deliveries
                             sales.credit_suppliers sales.supply_credit_payments sales.fuel_dispatches]
    },
    "farms" => {
      "farms" => %w[farms.home],
      "farms.payrolls" => %w[farms.payrolls farms.members farms.roles farms.tasks farms.timesheets farms.payments farms.advances farms.expenses
                             processes.payroll_payment processes.harvest processes.payroll_several_roles processes.payroll_loans],
      "farms.farms" => %w[farms.farms farms.coffee_varieties],
      "farms.expense_categories" => %w[farms.expense_categories]
    },
    "loans" => {
      "loans" => %w[loans.home processes.loan_interest processes.payer_score],
      "loans.loans" => %w[loans.loans loans.payments loans.borrowers trading.loan_settlements loans.invoice_settlements processes.coffee_payment
                          loans.document_prints processes.private_documents],
      "loans.credit_accounts" => %w[loans.credit_accounts],
      "loans.coffee_collection" => %w[loans.coffee_collections],
      "loans.collection_calendar" => %w[loans.collection_calendars],
      "loans.portfolio" => %w[loans.portfolios],
      "loans.seasons" => %w[loans.seasons],
      "loans.daily_close" => %w[loans.daily_closes],
      "loans.simulation" => %w[loans.simulations]
    },
    "finance" => {
      "finance" => %w[processes.finance_money finance.home],
      "finance.movements" => %w[finance.movements],
      "finance.incomes" => %w[finance.incomes finance.other_incomes],
      "finance.expenses" => %w[finance.expenses finance.expense_receipts],
      "finance.accounts" => %w[finance.money_accounts finance.account_transfers finance.cash_counts finance.account_squares finance.opening_balances],
      "finance.consolidation" => %w[finance.consolidations],
      "finance.budget" => %w[finance.budgets],
      "finance.staff" => %w[processes.staff_payroll finance.staff_members finance.staff_roles finance.staff_sheets finance.staff_payments
                            finance.staff_advances finance.staff_goals],
      "finance.owner_loans" => %w[finance.owner_loans finance.owner_loan_payments],
      "finance.categories" => %w[finance.categories],
      ":admin" => %w[finance.profits]
    },
    "reports" => { "reports.reports" => %w[reports.reports reports.saved_reports processes.saved_reports] },
    "administration" => {
      "administration" => %w[administration.home],
      "administration.people" => %w[administration.people administration.producers administration.document_prints person_panels],
      "administration.farms" => %w[administration.farms],
      "administration.zones" => %w[administration.zones],
      ":admin" => %w[administration.users administration.audit_events administration.business_day_closes administration.site_settings
                     administration.private_documents administration.person_merges processes.person_merge administration.fingerprint_stations
                     administration.fingerprints],
      ":main" => %w[administration.control_centers administration.maintenance_tasks administration.maintenance_runs administration.backups
                    administration.satisfaction_responses administration.assistant_reports]
    }
  }.freeze

  # Not something a person looks up: pieces of another screen, the pages
  # before signing in, and the ones between the main user and the client.
  LEFT_OUT = %w[picker_searches person_duplicates profile_photos site_logos sessions satisfaction_surveys system_pauses completion_contracts
                administration.completion_contracts fingerprint_bridge.templates trading.idle_producers.card].freeze

  Guide = Data.define(:key, :guide) do
    def dom_id = "guide-#{key.parameterize}"
    def text = [ guide.title, guide.summary, *guide.steps, *guide.formulas, *guide.tips, *guide.effects ].join(" ")
  end
  Group = Data.define(:access, :guides)
  Section = Data.define(:key, :tasks, :groups) do
    def name = key == START ? I18n.t("manual.start") : AppModule.human_name(key)
    def guides = groups.flat_map(&:guides)
    def icon = key == START ? :home : key.to_sym
  end
  Results = Data.define(:tasks, :guides) do
    def any? = tasks.any? || guides.any?
  end

  def initialize(user)
    @user = user
  end

  def sections
    @sections ||= SECTIONS.filter_map do |key|
      groups = PAGES.fetch(key).filter_map do |access, places|
        next unless opens?(access)

        guides = places.flat_map { self.class.guide_keys(it) }.select { fills?(access, it) }.map { Guide.new(key: it, guide: HelpGuide.new("help_guides.#{it}")) }
        Group.new(access:, guides:) if guides.any?
      end
      tasks = tasks_of(key)
      Section.new(key:, tasks:, groups:) if groups.any? || tasks.any?
    end
  end

  def section(key) = sections.find { it.key == key.to_s }
  def tasks = sections.flat_map(&:tasks)
  def task(key) = tasks.find { it.key == key.to_s }

  # What has every word searched, without minding accents or capitals: the
  # ones that have them in the title first.
  def search(query)
    words = self.class.plain(query.to_s.first(MAX_QUERY)).split
    return Results.new(tasks: [], guides: []) if words.empty?

    Results.new(tasks: matching(tasks, words, &:title), guides: matching(sections.flat_map(&:guides).uniq, words) { it.guide.title }.first(MAX_RESULTS))
  end

  def self.plain(text) = I18n.transliterate(text.to_s).downcase

  # "trading.purchases" => every screen of that controller, in the order of
  # its text; "trading.idle_producers.index" or "processes.x" => that one.
  def self.guide_keys(place)
    return [ place ] if place.start_with?("processes.")

    node = I18n.t("help_guides.screens.#{place}", raise: true)
    node.key?(:title) ? [ "screens.#{place}" ] : node.keys.map { "screens.#{place}.#{it}" }
  end

  private
    def tasks_of(section) = ManualTask.all.select { it.section == section && it.for?(@user) }

    def opens?(access)
      case access
      when ":everyone" then true
      when ":assistant" then AssistantPolicy.new(@user, :assistant).show?
      when ":admin" then @user.active? && @user.admin?
      when ":main" then @user.data_exporter?
      else @user.can?(access, :read)
      end
    end

    # A form is only for who can save something there.
    def fills?(access, key)
      return true if access.start_with?(":") || !key.end_with?(".form")

      %i[create update destroy].any? { @user.can?(access, it) }
    end

    def matching(pages, words)
      found = pages.filter_map do |page|
        title = self.class.plain(yield(page))
        text = self.class.plain(page.text)
        [ page, words.all? { title.include?(it) } ? 0 : 1 ] if words.all? { text.include?(it) }
      end
      found.sort_by.with_index { |(_, rank), index| [ rank, index ] }.map(&:first)
    end
end
