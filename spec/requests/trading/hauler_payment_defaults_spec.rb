require "rails_helper"

# Haulers are paid in cash, in abonos during the season or at its end
# (client, 2026-12-18): the payment starts in cash, with its account.
RSpec.describe "Paying a hauler" do
  let(:admin) { create(:user, :admin) }

  before { sign_in admin }

  it "starts in cash with the cash account, and takes an abono of part of the balance" do
    cash = create(:money_account, name: "Caja principal", kind: "cash", default_for: %w[cash])
    hauler = create(:hauler)
    create(:purchase, hauler:, gross_weight: 1_000)

    get new_trading_hauler_payment_path(hauler)
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("#hauler_payment_payment_method option[selected]")["value"]).to eq("cash")
    expect(page.at_css("#hauler_payment_money_account_id option[selected]")["value"]).to eq(cash.id.to_s)

    post trading_hauler_payments_path(hauler), params: { hauler_payment: { amount: "50", payment_method: "cash", paid_on: Time.zone.today,
                                                                           money_account_id: cash.id } }
    expect(hauler.reload.paid_total).to eq(50)
    expect(hauler.balance).to be_positive
  end
end
