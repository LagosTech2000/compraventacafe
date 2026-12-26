require "rails_helper"

# The switches of Utilidad answer at once, with no button, and stay as the
# user left them (Fernando, 2026-12-24).
RSpec.describe "Utilidad", type: :system do
  it "recalculates when a switch changes" do
    admin = create(:user, :admin)
    sign_in_as(admin)
    create(:other_income, amount: 1_000)
    create(:expense, amount: 300)
    visit finance_profit_path
    expect(page).to have_text("700.00")
    find("#profit-switch-expenses").click
    expect(page).to have_no_text("700.00")
    visit finance_profit_path
    expect(page).to have_css("#profit-switch-expenses:not(:checked)")
  end
end
