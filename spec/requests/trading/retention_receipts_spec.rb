require "rails_helper"

RSpec.describe "Retention receipts" do
  let(:producer) { create(:producer) }
  let(:receipt) { create(:retention_receipt, producer:) }

  before { create(:purchase, producer:, gross_weight: 1_000) }

  def user_with(**flags) = create(:user).tap { create(:permission, user: it, module_key: "trading", can_read: true, **flags) }

  it "is made by who creates in Productores, counting everybody's purchases" do
    user = user_with(can_create: true)
    sign_in user
    post trading_producer_retention_receipts_path(producer),
         params: { retention_receipt: { season_year: Season.current.year, price_per_quintal: "7500", issued_on: Time.zone.today } }
    made = RetentionReceipt.sole
    expect(response).to redirect_to(trading_producer_retention_receipt_path(producer, made))
    expect(made).to have_attributes(created_by: user, quintals: RetentionReceipt.quintals_by_season(producer).values.sole)
  end

  it "is not made nor voided by who only sees, nor voided without being an administrator" do
    sign_in user_with(can_create: false)
    post trading_producer_retention_receipts_path(producer),
         params: { retention_receipt: { season_year: Season.current.year, price_per_quintal: "7500", issued_on: Time.zone.today } }
    expect(RetentionReceipt.count).to eq(0)

    sign_in user_with(can_create: true, can_update: true, can_destroy: true)
    post trading_producer_retention_receipt_void_path(producer, receipt), params: { retention_receipt: { void_reason: "No" } }
    expect(receipt.reload).not_to be_voided
  end

  it "says VOIDED on the paper, once an administrator voids it" do
    sign_in create(:user, :admin)
    post trading_producer_retention_receipt_void_path(producer, receipt), params: { retention_receipt: { void_reason: "Prueba" } }
    get trading_producer_retention_receipt_path(producer, receipt)
    expect(Nokogiri::HTML(response.body).css("article").map(&:text)).to all(include("ANULADO"))
  end

  it "ignores the business's details sent by who is not an administrator" do
    sign_in user_with(can_update: true)
    patch trading_producer_retention_details_path(producer),
          params: { producer: { ihcafe_code: "00-00-00000", person_attributes: { id: producer.person_id, phone: "99990000" } },
                    site_setting: { ihcafe_code: "I-4-2-0001" } }
    expect(producer.reload).to have_attributes(ihcafe_code: "00-00-00000")
    expect(producer.person.phone).to eq("99990000")
    expect(SiteSetting.current.ihcafe_code).to be_nil
  end

  it "goes with the producer when people are merged, unless both have one of the season" do
    primary = create(:producer)
    create(:purchase, producer: primary)
    moved = receipt
    expect(PersonMerge.new(primary: primary.person, secondary: producer.person).save).to be(true)
    expect(moved.reload.producer).to eq(primary)

    other = create(:producer)
    create(:purchase, producer: other)
    create(:retention_receipt, producer: other)
    merge = PersonMerge.new(primary: primary.person.reload, secondary: other.person)
    expect(merge.save).to be(false)
    expect(merge.errors.full_messages.to_sentence).to include("comprobante de retención")
  end
end
