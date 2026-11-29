require "rails_helper"

# Nothing is cut on paper (Fernando, 2026-11-29: the estado de cuenta lost
# its history from the second sheet on): hidden tabs print, what scrolls
# prints whole, and with a window open the topmost one prints, not the page
# behind it.
RSpec.describe "Printing", type: :system do
  let(:admin) { create(:user, :admin) }
  let(:person) { create(:person, first_names: "Ana", last_names: "Larga") }

  def print_media = page.driver.browser.page.command("Emulation.setEmulatedMedia", media: "print")
  def screen_media = page.driver.browser.page.command("Emulation.setEmulatedMedia", media: "")
  def style(selector, property) = page.evaluate_script("getComputedStyle(document.querySelector(#{selector.to_json})).getPropertyValue(#{property.to_json})")

  before do
    loan = create(:loan, person:, cash_amount: 1_000, monthly_interest_rate: 2, disbursed_on: Time.zone.today - 60, due_on: Time.zone.today + 30)
    create(:loan_payment, loan:, amount: 100, paid_on: Time.zone.today - 10, payment_method: "cash")
    sign_in_as(admin)
  end

  it "prints every tab of the estado de cuenta, and the window open instead of the page behind" do
    visit loans_credit_account_path(person)
    expect(page).to have_text("Ana Larga")
    expect(style("#account-history", "display")).to eq("none")
    print_media
    expect(style("#account-history", "display")).to eq("block")
    screen_media

    visit loans_credit_accounts_path
    first("a", text: "Detalle").click
    expect(page).to have_css("dialog[open]", text: "Historial")
    print_media
    expect(style("dialog.modal[open]", "position")).not_to eq("fixed")
    expect(style("dialog.modal[open]", "overflow-y")).to eq("visible")
    expect(style("dialog.modal[open]", "max-height")).to eq("none")
    expect(style("body > div", "display")).to eq("none")
  ensure
    screen_media
  end
end
