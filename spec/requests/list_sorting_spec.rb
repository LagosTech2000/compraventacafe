require "rails_helper"

# Every column of every list sorts (Fernando, 2026-10-13): each list that
# loads page by page answers every column it declares (ListFilter#sorts),
# both ways, and every header of its table is a sort link.
RSpec.describe "Sorting every list" do
  let(:admin) { create(:user, :admin) }
  let(:producer) { create(:producer, person: create(:person, zone: create(:zone))) }
  let(:daily) { create(:payroll, starts_on: Time.zone.today - 10) }
  let(:task_payroll) { create(:payroll, kind: "task", starts_on: Time.zone.today - 10) }
  let(:hauler) { create(:hauler) }
  let(:buyer) { create(:buyer) }

  def page = Nokogiri::HTML(response.body)

  before do
    purchase = create(:purchase, producer:)
    create(:purchase, producer:, hauler:)
    create(:hauler_payment, hauler:, amount: 10)
    InvoiceIssuer.new(producer:, user: admin, purchase_ids: [ purchase.id ], payment_status: "pending").call
    create(:loan, person: producer.person)
    create(:supply_entry, supply: create(:supply))
    create(:supply_exit)
    create(:buyer_advance)
    CoffeeVariety.create!(name: "Parainema")
    create(:credit_supplier, credit_interest: "monthly", interest_rate: 2)
    PaidFeature.ensure_all!.each { it.update!(enabled: true) }
    OwnerLoan.create!(owner_name: "Don Rey", lender_name: "Banco", disbursed_on: Time.zone.today, principal: 1_000, created_by: admin)
    create(:loan, disbursed_on: Time.zone.today, due_on: Time.zone.today + 30, supply_items_attributes: [ { supply_id: Supply.first.id, quantity: 1, unit_price: 5 } ])
    create(:farm, producer:)
    create(:payroll_advance, member: create(:payroll_member, payroll: daily))
    create(:payroll_expense, payroll: daily)
    PayrollTask.create!(payroll: task_payroll, name: "Chapia", amount: 1_000)
    create(:sale, buyer:)
    create(:shipment, buyer:)
    create(:warehouse_transfer, net_weight: 1)
    create(:expense)
    create(:other_income)
    create(:staff_member)
    create(:shipment, buyer:, carrier: create(:carrier), vehicle: create(:vehicle))
    create(:coffee_conversion, :finished)
    create(:purchase, purchased_at: 20.days.ago) # a producer that stopped selling
    create(:coffee_batch)
    # Last: from a count on, nothing takes more than there is.
    create(:stock_count, created_by: admin, reason: "initial_count")
    sign_in admin
  end

  LISTS = {
    ZoneFilter => -> { trading_zones_path },
    PersonFilter => -> { administration_people_path },
    UserFilter => -> { administration_users_path },
    AuditEventFilter => -> { administration_audit_events_path },
    ProducerFilter => -> { trading_producers_path },
    HaulerFilter => -> { trading_haulers_path },
    HaulerPurchaseFilter => -> { trading_hauler_path(hauler) },
    SupplyFilter => -> { sales_supplies_path },
    FarmFilter => -> { farms_farms_path },
    CreditAccountFilter => -> { loans_credit_accounts_path },
    PurchaseFilter => -> { trading_purchases_path(from: "", to: "") },
    ProducerPurchaseFilter => -> { trading_producer_path(producer, tab: "purchases") },
    InvoiceFilter => -> { trading_invoices_path },
    ProducerInvoiceFilter => -> { trading_producer_path(producer, tab: "invoices") },
    LoanFilter => -> { loans_loans_path },
    PayrollFilter => -> { farms_payrolls_path },
    PayrollPeriodFilter => -> { farms_payroll_path(daily, tab: "periods") },
    PayrollMemberFilter => -> { farms_payroll_path(daily, tab: "members") },
    PayrollLoanFilter => -> { farms_payroll_path(daily, tab: "loans") },
    PayrollTaskFilter => -> { farms_payroll_path(task_payroll, tab: "tasks") },
    PayrollExpenseFilter => -> { farms_payroll_path(daily, tab: "expenses") },
    PayrollAdvanceFilter => -> { farms_payroll_path(daily, tab: "advances") },
    ShipmentFilter => -> { sales_shipments_path },
    SaleFilter => -> { sales_sales_path },
    BuyerFilter => -> { sales_buyers_path },
    BuyerSaleFilter => -> { sales_buyer_path(buyer, tab: "sales") },
    BuyerShipmentFilter => -> { sales_buyer_path(buyer, tab: "shipments") },
    StockLedgerFilter => -> { sales_stock_path },
    CoffeeConversionFilter => -> { sales_coffee_conversions_path },
    MovementFilter => -> { finance_movements_path(from: "", to: "") },
    IncomeFilter => -> { finance_incomes_path(from: "", to: "") },
    StaffMemberFilter => -> { finance_staff_members_path },
    CarrierFilter => -> { sales_carriers_path },
    VehicleFilter => -> { sales_vehicles_path },
    VehicleTypeFilter => -> { sales_vehicle_types_path },
    CreditSupplierFilter => -> { sales_credit_suppliers_path },
    WarehouseFilter => -> { sales_warehouses_path },
    ProcessingSiteFilter => -> { sales_processing_sites_path },
    WarehouseTransferFilter => -> { sales_warehouse_transfers_path },
    StockCountFilter => -> { sales_stock_counts_path },
    StaffRoleFilter => -> { finance_staff_roles_path },
    ExpenseFilter => -> { finance_expenses_path(from: "", to: "") },
    FinanceCategoryFilter => -> { finance_categories_path },
    ExpenseCategoryFilter => -> { farms_expense_categories_path },
    ConsolidationFilter => -> { finance_consolidation_path(with_account: "1") },
    SupplyExitFilter => -> { sales_supply_exits_path },
    CoffeeVarietyFilter => -> { farms_coffee_varieties_path },
    OwnerLoanFilter => -> { finance_owner_loans_path },
    BuyerAdvanceFilter => -> { sales_buyer_advances_path },
    BatchInvoiceFilter => -> { new_sales_coffee_batch_invoice_path(CoffeeBatch.first) },
    CoffeeCollectionFilter => -> { loans_coffee_collection_path },
    SupplyEntryFilter => -> { sales_supply_stock_path },
    IdleProducerFilter => -> { trading_idle_producers_path },
    SupplyDeliveryFilter => -> { sales_supply_deliveries_path(status: "all") },
    CoffeeBatchFilter => -> { sales_coffee_batches_path }
  }.freeze

  it "covers every list filter" do
    names = Dir[Rails.root.join("app/models/*_filter.rb")].map { File.basename(it, ".rb").camelize } -
            %w[ListFilter MoneyAccountFilter] - # cards only, no table
            %w[FuelDispatchFilter] # sums, every row shown: sorted in the browser (table-sort)
    expect(LISTS.keys.map(&:name)).to match_array(names)
  end

  LISTS.each do |filter_class, path|
    it "sorts #{filter_class.name.delete_suffix("Filter")} by each of its columns, both ways" do
      base = instance_exec(&path)
      get base
      expect(response).to have_http_status(:ok)

      table = page.css("table.data-table").find { |candidate| candidate.at_css("th a.sort-link") }
      headers = table.css("thead th").reject { it["class"].to_s.match?(/cell-actions|cell-select/) }
      expect(headers).to all(satisfy { it.at_css("a.sort-link") }), "headers without sort: #{headers.reject { it.at_css("a.sort-link") }.map(&:text)}"

      filter_class.sortings.each_key do |key|
        %w[asc desc].each do |dir|
          get "#{base}#{base.include?("?") ? "&" : "?"}sort=#{key}&dir=#{dir}"
          expect(response).to have_http_status(:ok), "#{key} #{dir}: #{response.status}"
        end
      end
    end
  end

  it "marks the column sorted by and offers the next order" do
    get trading_zones_path(sort: "name", dir: "asc")
    header = page.at_css("th[aria-sort=ascending]")
    expect(header.text).to include("Nombre", "▲")
    link = header.at_css("a")
    expect(link["href"]).to include("sort=name", "dir=desc")
    expect(link["data-turbo-frame"]).to eq("zones-list")
    expect(link["data-turbo-action"]).to eq("advance")

    get trading_zones_path(sort: "name", dir: "desc")
    expect(page.at_css("th[aria-sort=descending] a")["href"]).not_to include("sort=")
  end
end
