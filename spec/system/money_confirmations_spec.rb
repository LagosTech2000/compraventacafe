require "rails_helper"

# Every screen that moves money confirms it first (client, 2026-12-21: all
# of the list but the internal payroll's advance): money that comes in adds
# to the account, money that goes out takes from it, and a transfer shows
# both accounts. «Revisar» goes back without saving.
RSpec.describe "Confirming a money movement before saving", type: :system do
  let(:admin) { create(:user, :admin) }
  let!(:account) { create(:money_account, name: "Caja principal", opening_balance: 10_000) }

  def review
    find("[data-payment-review-dialog][open]")
  end

  it "Comercialización: a collection of a sale adds to the account and lowers what is owed" do
    sale = create(:sale)
    owed = sale.balance_due
    sign_in_as(admin)
    visit new_sales_sale_payment_path(sale)

    fill_in "sale_payment_amount", with: "1000"
    select "Efectivo", from: "sale_payment_payment_method"
    select "Caja principal", from: "sale_payment_money_account_id"
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_text("Entra: L 1,000.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 11,000.00")
      expect(page).to have_css("[data-review-document-after]",
                               text: "L #{ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", owed - 1000))}")
      click_button "Revisar"
    end
    expect(SalePayment.count).to eq(0)

    find("main form [type=submit]").click
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(SalePayment.last).to have_attributes(amount: 1000, money_account: account)
  end

  it "Comercialización: a use of the business moves no money and asks nothing" do
    sign_in_as(admin)
    visit new_sales_supply_exit_path

    choose "Uso del negocio"
    expect(page).to have_css("[data-supply-exit-target=kind][data-review-skip=true]:checked")
  end

  it "Préstamos: an abono adds to the account and lowers what the loan owes" do
    loan = create(:loan)
    sign_in_as(admin)
    visit new_loans_loan_payment_path(loan)

    fill_in "loan_payment_amount", with: "500"
    select "Efectivo", from: "loan_payment_payment_method"
    select "Caja principal", from: "loan_payment_money_account_id"
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_text("Entra: L 500.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 10,500.00")
      expect(page).to have_css("[data-review-document]", text: "Lo que debe del préstamo")
    end
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(loan.payments.sum(:amount)).to eq(500)
  end

  it "Fincas: an expense of a payroll takes from the account" do
    payroll = create(:payroll)
    create(:expense_category, name: "Transporte")
    sign_in_as(admin)
    visit new_farms_payroll_expense_path(payroll)

    select "Transporte", from: "payroll_expense_expense_category_id"
    fill_in "payroll_expense_description", with: "Pick-up al corte"
    fill_in "payroll_expense_amount", with: "300"
    select "Caja principal", from: "payroll_expense_money_account_id"
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_text("Sale: L 300.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 9,700.00")
    end
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(payroll.expenses.last.amount).to eq(300)
  end

  it "Control financiero: a transfer shows the account it leaves and the one it reaches" do
    create(:money_account, name: "Banco Atlántida", opening_balance: 2_000)
    sign_in_as(admin)
    visit new_finance_account_transfer_path

    select "Caja principal", from: "account_transfer_from_account_id"
    select "Banco Atlántida", from: "account_transfer_to_account_id"
    fill_in "account_transfer_amount", with: "4000"
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_css("[data-review-account]", text: "Caja principal")
      expect(page).to have_css("[data-review-account-after]", text: "L 6,000.00")
      expect(page).to have_css("[data-review-to-account]", text: "Banco Atlántida")
      expect(page).to have_css("[data-review-to-account-after]", text: "L 6,000.00")
    end
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(AccountTransfer.last.amount).to eq(4000)
  end

  it "Control financiero: another income adds to the account" do
    sign_in_as(admin)
    visit new_finance_other_income_path

    fill_in "other_income_concept", with: "Alquiler de la bodega"
    fill_in "other_income_amount", with: "750"
    select "Caja principal", from: "other_income_money_account_id"
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_text("Entra: L 750.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 10,750.00")
    end
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(OtherIncome.last.amount).to eq(750)
  end

  # Client, 2026-12-21: the carrier's trip is paid from the cash box, changeable.
  it "Comercialización: a shipment with a trip price takes it from the cash box" do
    account.update!(default_for: %w[cash])
    create(:purchase, gross_weight: 2_000)
    create(:buyer, name: "Beneficio Norte")
    create(:carrier, name: "Fletes del Norte")
    sign_in_as(admin)
    visit new_sales_shipment_path
    select "Beneficio Norte", from: "shipment_buyer_id"
    fill_in "shipment_origin_gross_weight", with: "1000"
    fill_in "shipment_origin_sacks", with: "6"
    select "Fletes del Norte", from: "shipment_carrier_id"
    fill_in "shipment_trip_price", with: "3500"
    expect(page).to have_select("shipment_trip_money_account_id", selected: "Caja principal")
    find("main form [type=submit]").click
    within(review) do
      expect(page).to have_text("Sale: L 3,500.00")
      expect(page).to have_css("[data-review-account-after]", text: "L 6,500.00")
    end
    confirm_payment
    expect(page).to have_no_css("[data-payment-review-dialog][open]")
    expect(Shipment.last).to have_attributes(trip_price: 3_500, trip_money_account: account, trip_paid_on: Time.zone.today)
  end
end
