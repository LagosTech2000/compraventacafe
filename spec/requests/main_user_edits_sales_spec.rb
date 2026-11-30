require "rails_helper"

# The main user (User::DATA_EXPORTER_ID) edits sales and advances
# completely, and changes what an advance applied to a sale took (Fernando,
# 2026-11-30: «que el usuario uno pueda editar ventas y anticipos
# completamente»). Nobody else does, administrators included. An advance
# is also applied by an amount in lempiras, not only by a %.
RSpec.describe "The main user edits sales and advances" do
  let(:admin) { create(:user, :admin) }
  let(:main) { make_data_exporter(create(:user, :admin)) }
  let(:buyer) { create(:buyer, name: "Exportadora Norte") }
  let!(:bank) { create(:money_account, name: "Banco", kind: "bank", bank_key: "bac", default_for: %w[transfer]) }

  def page = Nokogiri::HTML(response.body)

  # What it charges is `total` exactly (the buyer's settlement), whatever the price rounds to.
  def sale_of(total, shipments: [ create(:shipment, :received, buyer:) ], settle: true)
    net = shipments.sum(&:destination_net_weight)
    sale = SaleIssuer.new(buyer:, user: admin, shipment_ids: shipments.map(&:id), payment_status: "pending",
                          sale: { price_unit: "pound", unit_price: (total / net).round(6).to_s, quintal_pounds: "120" }).call.sale
    sale.settle!(buyer_total: total, reason: "Liquidación") if settle
    sale
  end

  def apply(advance, sale, **share)
    post sales_advance_applications_path, params: { advance_id: advance.id, applied_on: Time.zone.today,
                                                    shares: { sale.id => { chosen: "1", **share } } }
  end

  describe "applying an advance by an amount" do
    before { sign_in admin }

    it "keeps the lempiras typed and works out its %" do
      advance = create(:buyer_advance, buyer:, amount: 30_000, money_account: bank)
      sale = sale_of(10_000)

      apply(advance, sale, by: "amount", amount: "3333.33", percent: "1")
      application = advance.reload.applications.sole
      expect(application).to have_attributes(amount: 3_333.33, percent: 11.1111)
      expect(sale.reload.paid_total).to eq(3_333.33)

      # By a %, as before: the % typed, its money worked out.
      other = sale_of(10_000)
      apply(advance, other, by: "percent", percent: "10", amount: "1")
      expect(advance.reload.applications.find_by(sale: other)).to have_attributes(amount: 3_000, percent: 10)
    end

    it "never takes more than what is left of the advance or what the sale owes" do
      advance = create(:buyer_advance, buyer:, amount: 5_000, money_account: bank)
      apply(advance, sale_of(10_000), by: "amount", amount: "5000.01")
      expect(flash[:alert]).to include("pasa del saldo del anticipo")
      apply(advance, sale_of(1_000), by: "amount", amount: "1000.01")
      expect(flash[:alert]).to include("pasa de lo que falta por cobrar")
      expect(BuyerAdvanceSale.count).to eq(0)
    end
  end

  describe "a sale" do
    it "is edited by the main user: price, date and shipments, recalculated" do
      first, second, third = create_list(:shipment, 3, :received, buyer:)
      sale = sale_of(6_000, shipments: [ first, second ])
      sign_in main

      get sales_sale_path(sale)
      expect(page.css("a").map(&:text)).to include("Editar venta")
      get edit_sales_sale_path(sale)
      expect(response).to have_http_status(:ok)
      expect(page.css("input[name='sale[shipment_ids][]'][checked]").map { it["value"].to_i }).to contain_exactly(first.id, second.id)
      expect(page.css("input[name='sale[shipment_ids][]']").map { it["value"].to_i }).to include(third.id)
      expect(page.at_css("select[name='sale[payment_status]']")).to be_nil

      patch sales_sale_path(sale), params: { sale: { sold_on: Time.zone.today, price_unit: "pound", unit_price: "10", quintal_pounds: "120",
                                                     observations: "Corregida", shipment_ids: [ second.id, third.id ] } }
      expect(response).to redirect_to(sales_sale_path(sale))
      sale.reload
      net = second.destination_net_weight + third.destination_net_weight
      expect(sale).to have_attributes(unit_price: 10, observations: "Corregida", net_weight: net, total: (net * 10).round(2))
      expect(sale.lines.active.map(&:shipment)).to contain_exactly(second, third)
      expect(first.reload).not_to be_sold
      expect(third.reload).to be_sold
    end

    it "refuses no shipments, another buyer's or one already sold, and keeps the sale as it was" do
      sale = sale_of(6_000)
      taken = create(:shipment, :received, buyer:).tap { sale_of(1_000, shipments: [ it ]) }
      foreign = create(:shipment, :received)
      sign_in main
      [ [], [ taken.id ], [ foreign.id ] ].each do |ids|
        patch sales_sale_path(sale), params: { sale: { price_unit: "pound", unit_price: "10", quintal_pounds: "120", shipment_ids: ids } }
        expect(response).to have_http_status(:unprocessable_content)
      end
      expect(sale.reload.lines.active.size).to eq(1)
      expect(sale.unit_price).not_to eq(10)
    end

    it "is marked overpaid when its new total is below what was collected" do
      sale = sale_of(6_000, settle: false)
      create(:sale_payment, sale:, amount: 5_000, payment_method: "cash")
      sign_in main
      patch sales_sale_path(sale), params: { sale: { price_unit: "pound", unit_price: "1", quintal_pounds: "120", shipment_ids: sale.lines.map(&:shipment_id) } }
      expect(sale.reload).to be_overpaid
      expect(sale).to be_paid
    end

    it "is not edited by an administrator" do
      sale = sale_of(6_000)
      sign_in admin
      patch sales_sale_path(sale), params: { sale: { unit_price: "1", shipment_ids: sale.lines.map(&:shipment_id) } }
      expect(sale.reload.unit_price).not_to eq(1)
    end
  end

  describe "an advance" do
    it "is edited by the main user; what was applied keeps its lempiras and its % follows" do
      advance = create(:buyer_advance, buyer:, amount: 10_000, money_account: bank)
      sale = sale_of(6_000)
      sign_in admin
      apply(advance, sale, by: "percent", percent: "40")
      get sales_buyer_buyer_advance_path(buyer, advance)
      expect(page.css("a").map(&:text)).not_to include("Editar anticipo")
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { amount: "1" } }
      expect(advance.reload.amount).to eq(10_000)

      sign_in main
      get edit_sales_buyer_buyer_advance_path(buyer, advance)
      expect(response).to have_http_status(:ok)
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { amount: "8000", received_on: Time.zone.yesterday, payment_method: "transfer",
                                                                                     money_account_id: bank.id, document_number: "TR-9" } }
      expect(response).to redirect_to(sales_buyer_buyer_advance_path(buyer, advance))
      expect(advance.reload).to have_attributes(amount: 8_000, document_number: "TR-9", received_on: Time.zone.yesterday, balance: 4_000)
      expect(advance.applications.sole).to have_attributes(amount: 4_000, percent: 50)
      expect(AccountBalance.new.for(bank)).to eq(bank.opening_balance + 8_000)

      # Down to what was applied: cancelled; below it, refused.
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { amount: "4000" } }
      expect(advance.reload).to have_attributes(amount: 4_000, status: "cancelled")
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { amount: "3999.99" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(advance.reload.amount).to eq(4_000)
    end

    it "changes to another buyer only if that one is a bank or its sales are that buyer's" do
      advance = create(:buyer_advance, buyer:, amount: 10_000, money_account: bank)
      sign_in admin
      apply(advance, sale_of(6_000), by: "amount", amount: "1000")
      sign_in main
      other = create(:buyer)
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { buyer_id: other.id } }
      expect(response).to have_http_status(:unprocessable_content)
      lender = create(:buyer, kind: "bank")
      patch sales_buyer_buyer_advance_path(buyer, advance), params: { buyer_advance: { buyer_id: lender.id } }
      expect(response).to redirect_to(sales_buyer_buyer_advance_path(lender, advance))
    end
  end

  describe "what an advance applied to a sale took" do
    it "is changed by the main user, by an amount or a %, and its collection follows" do
      advance = create(:buyer_advance, buyer:, amount: 10_000, money_account: bank, received_on: 5.days.ago)
      sale = sale_of(6_000)
      sign_in admin
      apply(advance, sale, by: "percent", percent: "40")
      application = advance.reload.applications.sole
      get sales_sale_path(sale)
      expect(page.css("a").map(&:text)).not_to include("Cambiar")
      patch sales_advance_application_path(application), params: { buyer_advance_sale: { by: "amount", amount: "1", applied_on: Time.zone.today } }
      expect(application.reload.amount).to eq(4_000)

      sign_in main
      get sales_sale_path(sale)
      expect(page.css("a").map(&:text)).to include("Cambiar")
      get edit_sales_advance_application_path(application, back: "sale")
      expect(response).to have_http_status(:ok)

      patch sales_advance_application_path(application), params: { back: "sale", buyer_advance_sale: { by: "amount", amount: "6000", applied_on: Time.zone.today } }
      expect(response).to redirect_to(sales_sale_path(sale))
      expect(application.reload).to have_attributes(amount: 6_000, percent: 60)
      expect(application.payment).to have_attributes(amount: 6_000)
      expect(sale.reload).to be_paid
      expect(advance.reload.balance).to eq(4_000)

      patch sales_advance_application_path(application), params: { buyer_advance_sale: { by: "percent", percent: "25", applied_on: Time.zone.today } }
      expect(application.reload).to have_attributes(amount: 2_500, percent: 25)
      expect(application.payment).to have_attributes(amount: 2_500, paid_on: Time.zone.today)
      expect(sale.reload).to be_partial

      # Never over what the sale owes nor before the sale.
      patch sales_advance_application_path(application), params: { buyer_advance_sale: { by: "amount", amount: "6000.01", applied_on: Time.zone.today } }
      expect(response).to have_http_status(:unprocessable_content)
      patch sales_advance_application_path(application), params: { buyer_advance_sale: { by: "amount", amount: "100", applied_on: 3.days.ago.to_date } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(application.reload.amount).to eq(2_500)
    end
  end
end
