require "rails_helper"

# Nothing breaks on a phone (Fernando, 2026-12-18: «revisa que en mobile no
# hayan limitaciones ni se quiebre nada»): every page with no parameters and
# the main detail pages, with data, at 390 px are no wider than the screen.
# A table scrolls inside its own box; a long name is cut with «…».
RSpec.describe "Pages on a phone" do
  let(:admin) { create(:user, :admin) }
  let(:producer) { create(:producer, person: create(:person, zone: create(:zone))) }
  let(:daily) { create(:payroll, starts_on: Time.zone.today - 10) }
  let(:task_payroll) { create(:payroll, kind: "task", starts_on: Time.zone.today - 10) }
  let(:hauler) { create(:hauler) }
  let(:buyer) { create(:buyer) }

  it "fit every page in 390 px, with no sideways scroll" do
    purchase = create(:purchase, producer:)
    create(:purchase, producer:, hauler:)
    create(:hauler_payment, hauler:, amount: 10)
    InvoiceIssuer.new(producer:, user: admin, purchase_ids: [ purchase.id ], payment_status: "pending").call
    create(:loan, person: producer.person)
    create(:supply_entry, supply: create(:supply))
    create(:supply_exit)
    create(:buyer_advance)
    CoffeeVariety.create!(name: "Parainema")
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
    create(:purchase, producer: create(:producer, person: create(:person, first_names: "María Fernanda Guadalupe", last_names: "Hernández Rodríguez de la Cruz")), purchased_at: 40.days.ago)
    gas = create(:supply, name: "Gasolina", unit: "litro", business_use: true)
    create(:supply_entry, supply: gas, quantity: 100, amount: 11_000)
    create(:supply_exit, kind: "business_use", vehicle: Vehicle.first, supply: gas, quantity: 20) # «Combustible» with its tables
    sign_in_as admin
    page.current_window.resize_to(390, 900)
    paths = Rails.application.routes.routes.filter_map do |route|
      next unless route.verb == "GET" && route.required_parts.empty?
      path = route.path.spec.to_s.sub("(.:format)", "")
      next if path.include?(":") || path.include?("(") || path.match?(/rails|cable|export|csv|backup|download|recede|up\z|assets|service-worker|manifest|webauthn|fingerprint_bridge|logout|session|site_logo/)
      path
    end.uniq
    helpers = Rails.application.routes.url_helpers
    paths += [ helpers.farms_payroll_path(daily), helpers.trading_producer_path(producer), helpers.farms_payroll_path(task_payroll),
               helpers.trading_purchase_path(Purchase.first), helpers.trading_invoice_path(Invoice.first), helpers.loans_loan_path(Loan.first),
               helpers.sales_shipment_path(Shipment.first), helpers.sales_sale_path(Sale.first), helpers.sales_buyer_path(buyer),
               helpers.sales_coffee_conversion_path(CoffeeConversion.first), helpers.sales_coffee_conversion_remission_path(CoffeeConversion.first),
               helpers.sales_shipment_remission_path(Shipment.first), helpers.sales_coffee_batch_path(CoffeeBatch.first),
               helpers.administration_person_path(producer.person), helpers.finance_staff_member_path(StaffMember.first),
               helpers.trading_hauler_path(hauler), helpers.finance_expense_path(Expense.first), helpers.loans_loan_path(Loan.last),
               helpers.farms_payroll_path(daily, tab: "members"), helpers.farms_payroll_path(daily, tab: "advances"),
               helpers.farms_payroll_path(daily, tab: "expenses"), helpers.trading_producer_path(producer, tab: "loans"),
               helpers.new_trading_purchase_path, helpers.new_sales_shipment_path, helpers.new_loans_loan_path,
               helpers.sales_fuel_dispatches_path(from: Time.zone.today - 30), helpers.new_sales_fuel_dispatches_path,
               helpers.sales_supply_exit_path(SupplyExit.dispatches.first) ]
    report = []
    paths.each do |path|
      visit path
      sleep 0.3
      width = page.evaluate_script("document.documentElement.scrollWidth")
      offenders = page.evaluate_script(<<~JS)
        (() => { const w = document.documentElement.clientWidth; const out = [];
          document.querySelectorAll("body *").forEach(e => { const r = e.getBoundingClientRect();
            if (r.width > 0 && r.right > w + 0.5 && !e.closest(".overflow-x-auto, [class*=overflow-x], .subnav, nav, dialog:not([open]), .sr-only, [hidden]")) {
              out.push(e.tagName + "." + (e.className && e.className.baseVal === undefined ? e.className : "").toString().slice(0, 80) + " → " + Math.round(r.right) + " «" + (e.innerText || "").slice(0, 40).replace(/\s+/g, " ") + "»") } });
          return out.slice(0, 4) })()
      JS
      report << "#{path}  width=#{width}\n    #{offenders.join("\n    ")}" if width > 390
    end
    expect(report).to be_empty, "pages wider than a phone:\n#{report.join("\n")}"
  end
end
