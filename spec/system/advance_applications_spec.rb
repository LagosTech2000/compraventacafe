require "rails_helper"

# Applying an advance to sales by a % of it or by lempiras (Fernando,
# 2026-11-16 and 2026-11-30; advance_shares_controller.js and
# percent_amount_controller.js): typing one fills the other, each marked
# sale shows what it still owes; passing what is free of the advance or
# what a sale owes keeps «Aplicar» off.
RSpec.describe "Advance applications", type: :system do
  let(:admin) { create(:user, :admin) }
  let(:buyer) { create(:buyer, name: "Exportadora Norte") }

  def sale_of(total)
    shipment = create(:shipment, :received, buyer:)
    SaleIssuer.new(buyer:, user: admin, shipment_ids: [ shipment.id ], payment_status: "pending",
                   sale: { price_unit: "pound", unit_price: (total / shipment.destination_net_weight).round(6).to_s, quintal_pounds: "120" }).call.sale
  end

  it "fills the lempiras from the % and the % from the lempiras, and applies what was typed last" do
    advance = create(:buyer_advance, buyer:, amount: 10_000)
    sale = sale_of(6_000)
    due = sale.balance_due
    sign_in_as(admin)
    visit new_sales_advance_application_path(advance_id: advance.id)

    row = find("tr[id='application_sale_#{sale.id}']")
    percent = row.find("input[name$='[percent]']", visible: :all)
    amount = row.find("input[name$='[amount]']", visible: :all)
    # It starts at what the sale owes.
    expect(amount.value).to eq(format("%.2f", due))
    row.find("input[type=checkbox]").check

    percent.fill_in(with: "70")
    expect(amount.value).to eq("7000.00")
    expect(row).to have_text("Pasa de lo que falta")
    expect(page).to have_button("Aplicar", disabled: true)
    expect(page).to have_text("Baja el % o la cantidad")

    percent.fill_in(with: "40")
    expect(amount.value).to eq("4000.00")
    left = ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", due - 4_000))
    expect(row).to have_text("Le queda L #{left} por cobrar")
    expect(page).to have_text("Toma 40 % del anticipo: L 4,000.00.")

    amount.fill_in(with: "3333.33")
    expect(percent.value).to eq("33.3333")
    expect(page).to have_text("L 3,333.33")

    # Emptied: «Aplicar» says why it is off.
    amount.send_keys([ :control, "a" ], :backspace)
    expect(page).to have_button("Aplicar", disabled: true)
    expect(page).to have_text("Escribe el % o la cantidad")

    amount.fill_in(with: "3333.33")
    click_button "Aplicar"
    expect(page).to have_text("Anticipo aplicado a 1 venta.")
    expect(advance.reload.applications.sole).to have_attributes(amount: 3_333.33, percent: 33.3333)
  end

  it "lets the main user change what was applied, by the % or the lempiras" do
    main = make_data_exporter(create(:user, :admin))
    advance = create(:buyer_advance, buyer:, amount: 10_000)
    sale = sale_of(6_000)
    application = BuyerAdvanceSale.create!(buyer_advance: advance, sale:, percent: 20, applied_on: Time.zone.today, created_by: admin)
    sign_in_as(main)
    visit sales_sale_path(sale)
    click_link "Cambiar"

    # The form opens over the sale or as its own page: its fields are unique.
    fill_in "% del anticipo", with: "30"
    expect(page).to have_field("Monto (L)", with: "3000.00")
    fill_in "Monto (L)", with: "2500"
    expect(page).to have_field("% del anticipo", with: "25")
    click_button "Guardar"
    expect(page).to have_text("Se cambió lo aplicado")
    expect(application.reload).to have_attributes(amount: 2_500, percent: 25)
    expect(application.payment.amount).to eq(2_500)
  end
end
