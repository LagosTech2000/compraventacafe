require "rails_helper"

# Made from the producer's page: the value follows the price, and «Llenar
# datos» completes what would print blank without losing what is typed.
RSpec.describe "Retention receipt", type: :system do
  let(:producer) { create(:producer) }

  before do
    create(:purchase, producer:, gross_weight: 1_000)
    SiteSetting.current.update!(business_name: "Compra de Café de Prueba")
  end

  it "is filled in, completed in a window on top, printed and voided" do
    quintals = RetentionReceipt.quintals_by_season(producer).values.sole
    sign_in_as(create(:user, :admin))
    visit trading_producer_path(producer, tab: "retentions")
    click_link "Hacer comprobante"
    fill_in "retention_receipt_price_per_quintal", with: "7500"
    expect(page).to have_css("[data-retention-receipt-target=total]",
                             text: ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", quintals * 7_500)))

    click_link "Llenar datos"
    fill_in "producer_ihcafe_code", with: "00-00-00000"
    fill_in "producer_person_attributes_address_line", with: "Aldea Ficticia"
    fill_in "site_setting_rtn", with: "08011990123456"
    fill_in "site_setting_ihcafe_code", with: "I-4-2-0001"
    fill_in "retention_license", with: "334-PRUEBA"
    click_button "Guardar datos"
    expect(page).to have_no_field("producer_ihcafe_code")
    expect(find("[data-retention-gaps-target=fields]").text).to eq("RTN, Teléfono, Departamento, Municipio y Propietario")
    expect(find_field("retention_receipt_price_per_quintal").value.delete(",")).to eq("7500")

    click_button "Guardar comprobante"
    expect(page).to have_css("article", count: 2, text: "Aldea Ficticia")
    expect(page).to have_css("article", count: 2, text: "334-PRUEBA")
    expect(RetentionReceipt.sole).to have_attributes(quintals:, total: (quintals * 7_500).round(2))

    click_link "Llenar datos"
    fill_in "site_setting_owner_name", with: "Dueña Ficticia"
    click_button "Guardar datos"
    expect(page).to have_css("article", count: 2, text: "Nombre: Dueña Ficticia")

    page.driver.resize(390, 800)
    expect(page.evaluate_script("document.documentElement.scrollWidth")).to be <= 390
    page.driver.resize(1280, 900)

    click_link "Anular"
    fill_in "retention_receipt_void_reason", with: "Prueba"
    click_button "Anular comprobante"
    expect(page).to have_css("article", text: "ANULADO")
    expect(RetentionReceipt.sole).to be_voided
  end
end
