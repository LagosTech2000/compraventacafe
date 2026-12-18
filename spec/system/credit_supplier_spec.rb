require "rails_helper"

# Choosing a credit supplier in an entry on credit proposes its usual
# interest (client, 2026-12-18).
RSpec.describe "Credit supplier in a supply entry", type: :system do
  it "puts the supplier's interest" do
    create(:credit_supplier, name: "Agrocomercial Gaitán", credit_interest: "annual", interest_rate: 18)
    create(:credit_supplier, name: "Agrocomercial Santa Fe")
    sign_in_as(create(:user, :admin))
    visit new_sales_supply_entry_path

    check "Al crédito"
    select "Agrocomercial Gaitán", from: "supply_entry_credit_supplier_id"
    expect(page).to have_select("supply_entry_credit_interest", selected: "Anual")
    expect(find_field("supply_entry_interest_rate").value).to eq("18.0")

    # One without a known interest leaves what was there.
    select "Agrocomercial Santa Fe", from: "supply_entry_credit_supplier_id"
    expect(page).to have_select("supply_entry_credit_interest", selected: "Anual")
  end
end
