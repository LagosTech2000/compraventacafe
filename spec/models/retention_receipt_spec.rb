require "rails_helper"

# The end-of-season retention receipt (Fernando, 2026-12-24).
RSpec.describe RetentionReceipt do
  let(:producer) { create(:producer) }
  let!(:purchase) { create(:purchase, producer:, gross_weight: 1_000) }
  let!(:quintals) { PurchaseCalculation.quintals(purchase.net_weight) }

  it "takes the season's quintals, without café corriente nor voided purchases, times its price" do
    create(:purchase, producer:, gross_weight: 500, common_coffee: true)
    create(:purchase, producer:, gross_weight: 700).void!(create(:user, :admin))

    receipt = create(:retention_receipt, producer:, price_per_quintal: 7_500)
    expect(receipt).to have_attributes(quintals:, total: (quintals * 7_500).round(2))
    expect(receipt.quintals).to eq(ProducerProfile.new(producer).season_quintals)
  end

  it "numbers them in order and keeps the figures when the purchases change" do
    receipt = create(:retention_receipt, producer:)
    other = create(:purchase)
    expect(create(:retention_receipt, producer: other.producer).number).to eq(receipt.number + 1)
    expect(receipt.changed_quintals).to be_nil

    purchase.update!(gross_weight: 900)
    expect(receipt.reload.quintals).to eq(quintals)
    expect(receipt.changed_quintals).to eq(PurchaseCalculation.quintals(purchase.net_weight))
  end

  it "is one per producer and season; voided, with a reason, leaves room for another" do
    receipt = create(:retention_receipt, producer:)
    expect(build(:retention_receipt, producer:)).not_to be_valid
    expect(described_class.pending_seasons(producer)).to be_empty

    admin = create(:user, :admin)
    expect { receipt.void!(admin, reason: " ") }.to raise_error(ActiveRecord::RecordInvalid)
    receipt.reload.void!(admin, reason: "Precio equivocado")
    expect { receipt.void!(admin, reason: "Otra vez") }.to raise_error(ActiveRecord::RecordInvalid)
    expect(create(:retention_receipt, producer:)).to be_persisted
  end

  it "needs quintals in the season, a price, and a farm of the producer" do
    expect(build(:retention_receipt, producer: create(:producer))).not_to be_valid
    expect(build(:retention_receipt, producer:, price_per_quintal: 0)).not_to be_valid
    expect(build(:retention_receipt, producer:, farm: Farm.for_producer(create(:producer), "Ajena"))).not_to be_valid
    expect(build(:retention_receipt, producer:, issued_on: Time.zone.tomorrow)).not_to be_valid
  end

  it "writes quantities in letters with their hundredths" do
    expect(NumberWords.hundredths(0.74)).to eq("cero con 74/100")
    expect(NumberWords.hundredths(12)).to eq("doce con 00/100")
  end

  it "keeps an operating license per season" do
    setting = SiteSetting.new(business_name: "Prueba", season_licenses: { "2025" => " 100-2025/2026 ", "x" => "no" })
    setting.season_licenses = { "2026" => "12-2026/2027" }
    expect(setting.operating_license(Season.new(2025))).to eq("100-2025/2026")
    setting.season_licenses = { "2025" => "" }
    expect(setting.operating_licenses).to eq("2026" => "12-2026/2027")
  end
end
