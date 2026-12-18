require "rails_helper"

# The credit suppliers' catalog (client, 2026-12-18) and an entry on credit
# that names one.
RSpec.describe "Credit suppliers", type: :request do
  let(:admin) { create(:user, :admin) }

  before { sign_in(admin) }

  it "registers a supplier with its usual interest and edits it" do
    post sales_credit_suppliers_path, params: { credit_supplier: { name: "  Agrocomercial  Gaitán ", credit_interest: "monthly", interest_rate: "2.5" } }
    supplier = CreditSupplier.find_by!(name: "Agrocomercial Gaitán")
    expect(supplier).to have_attributes(credit_interest: "monthly", interest_rate: 2.5)

    patch sales_credit_supplier_path(supplier), params: { credit_supplier: { credit_interest: "none", interest_rate: "3", active: "0" } }
    expect(supplier.reload).to have_attributes(credit_interest: "none", interest_rate: nil, active: false)

    get sales_credit_suppliers_path(status: "inactive")
    expect(response.body).to include("Agrocomercial Gaitán")
  end

  it "refuses a repeated name and a missing rate" do
    create(:credit_supplier, name: "Agrocomercial Santa Fe")
    expect {
      post sales_credit_suppliers_path, params: { credit_supplier: { name: "agrocomercial santa fe" } }
    }.not_to change(CreditSupplier, :count)
    expect(response).to have_http_status(:unprocessable_content)

    expect(CreditSupplier.new(name: "Otro", credit_interest: "annual")).not_to be_valid
    expect(CreditSupplier.new(name: "Otro")).to be_valid
  end

  it "keeps the supplier of an entry on credit and shows it" do
    supplier = create(:credit_supplier, name: "Agrocomercial Gaitán", credit_interest: "monthly", interest_rate: 2)
    supply = create(:supply)
    category = create(:finance_category, kind: "investment")

    post sales_supply_entries_path, params: { supply_entry: {
      received_on: Date.current, on_credit: "1", credit_supplier_id: supplier.id, credit_interest: "monthly", interest_rate: "2",
      finance_category_id: category.id, lines_attributes: { "0" => { supply_id: supply.id, quantity: "10", amount: "5000" } }
    } }
    entry = SupplyEntry.last
    expect(entry.credit_supplier).to eq(supplier)

    get sales_supply_entry_path(entry)
    expect(response.body).to include("Agrocomercial Gaitán")
  end

  it "drops the supplier when the entry is paid now" do
    supplier = create(:credit_supplier)
    entry = SupplyEntry.new(credit_supplier: supplier, on_credit: false)
    entry.send(:clear_credit)
    expect(entry.credit_supplier).to be_nil
  end

  it "lets a user without the supplies' permission not see it" do
    sign_in(create(:user))
    get sales_credit_suppliers_path
    expect(response).to have_http_status(:redirect).or have_http_status(:forbidden)
  end
end
