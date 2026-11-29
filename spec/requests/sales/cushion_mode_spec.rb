require "rails_helper"

# «Modo colchón» (Fernando, 2026-11-29): each user chooses to see the
# Resumen of Comercialización without decimals (towards zero) and, at its
# foot, what was cut; nothing else changes.
RSpec.describe "Comercialización's cushion mode" do
  let(:admin) { create(:user, :admin) }
  let(:other) { create(:user, :admin) }

  def page = Nokogiri::HTML(response.body)
  def first_step = page.at_css("[data-live-value]").text.squish

  before do
    create(:purchase, gross_weight: 1_000, purchased_at: 1.day.ago)
    create(:sale)
  end

  it "cuts the figures of the Resumen for whoever turns it on, sums what was cut, and leaves the rest as it was" do
    sign_in admin
    get sales_root_path
    expect(first_step).to include("1,000.00 lb brutas (487.06 lb netas)")
    expect(page.at_css("[data-cushion]")).to be_nil

    patch sales_cushion_mode_path, params: { on: "1" }
    expect(admin.reload).to be_sales_cushion
    get sales_root_path
    expect(first_step).to include("1,000 lb brutas (487 lb netas)")
    expect(page.at_css("[data-cushion]").text).to include("Colchón de decimales", "lb", "QQ")
    expect(page.at_css("[data-cushion-switch] button[aria-pressed='true']").text).to eq("Modo colchón")

    get sales_stock_path
    expect(response.body).to include("487.06")

    sign_in other
    get sales_root_path
    expect(page.at_css("[data-cushion]")).to be_nil

    sign_in admin
    patch sales_cushion_mode_path, params: { on: "0" }
    expect(admin.reload).not_to be_sales_cushion
  end

  it "cuts towards zero and keeps what was cut with its sign" do
    cushion = DecimalCushion.new
    expect(cushion.cut(:pounds, BigDecimal("5.86"))).to eq(5)
    expect(cushion.cut(:pounds, BigDecimal("-5.36"))).to eq(-5)
    expect(cushion.total(:pounds)).to eq(BigDecimal("0.5"))
  end
end
