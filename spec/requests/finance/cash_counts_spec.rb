require "rails_helper"

# Cash counts from an account's page (Fernando, 2026-10-25).
RSpec.describe "Finance cash counts" do
  let(:admin) { create(:user, :admin) }
  let!(:box) { create(:money_account, name: "Caja", opening_balance: 2_000, default_for: %w[cash]) }

  def page = Nokogiri::HTML(response.body)

  before { sign_in admin }

  it "counts the cash box, shows the difference on the account and removes it, audited" do
    get new_finance_cash_count_path(account: box.id)
    expect(response).to have_http_status(:ok)
    expect(page.at_css("select#cash_count_money_account_id option[selected]").text).to eq("Caja")

    post finance_cash_counts_path, params: { cash_count: { money_account_id: box.id, counted_on: Time.zone.today, counted_amount: "1950",
                                                           observations: "Faltan 50" } }
    count = CashCount.sole
    expect(response).to redirect_to(finance_money_account_path(box))
    expect(flash[:notice]).to include("−L 50.00")
    expect(count).to have_attributes(system_balance: 2_000, created_by: admin)
    expect(AuditEvent.where(auditable: count, action: "create")).to exist

    get finance_money_account_path(box)
    expect(page.at_css("[data-cash-count]").text.squish).to include("L 2,000.00", "L 1,950.00", "−L 50.00", admin.name, "Faltan 50")

    delete finance_cash_count_path(count)
    expect(CashCount.count).to eq(0)
  end

  # Movimientos leaves the adjustments out (Fernando, 2026-11-23); the balance keeps them.
  it "keeps its adjustment in the balance but out of Movimientos" do
    post finance_cash_counts_path, params: { cash_count: { money_account_id: box.id, counted_on: Time.zone.today, counted_amount: "1950" } }
    expect(AccountBalance.new.for(box)).to eq(1_950)
    expect(MoneyMovements.new(account: box.id).all.map(&:source)).to include("cash_counts")

    get finance_movements_path
    expect(response.body).not_to include(I18n.t("money_movements.cash_count"))
    expect(page.css("select#source option").map { it["value"] }).not_to include("cash_counts")
  end

  it "keeps the form when the date is in the future" do
    post finance_cash_counts_path, params: { cash_count: { money_account_id: box.id, counted_on: Time.zone.today + 1, counted_amount: "10" } }
    expect(response).to have_http_status(:unprocessable_content)
  end

  # An account's statement ends in its balance, the adjustments included (Fernando, 2026-11-29).
  it "keeps the adjustment in the account's statement, which ends in its balance" do
    post finance_cash_counts_path, params: { cash_count: { money_account_id: box.id, counted_on: Time.zone.today, counted_amount: "1950" } }
    get finance_money_account_path(box)
    expect(response.body).to include(I18n.t("money_movements.cash_count"))
    filter = MovementFilter.new(ActionController::Parameters.new({}).permit!)
    filter.user = admin
    filter.fixed_account = box.id.to_s
    rows, = filter.results(nil)
    expect(rows.first.balance).to eq(AccountBalance.new.for(box))
  end

  # About five rows, scrolling inside (Fernando, 2026-11-29).
  it "lists the counts in a box that scrolls" do
    6.times { |i| box.cash_counts.create!(counted_on: Time.zone.today - 10 + i, counted_amount: 2_000, created_by: admin) }
    get finance_money_account_path(box)
    expect(page.at_css("[data-cash-counts-scroll]")["class"]).to include("max-h-64", "overflow-auto")
    expect(response.body).to include("6 arqueos")
  end
end
