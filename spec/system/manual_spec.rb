require "rails_helper"

RSpec.describe "Manual", type: :system do
  it "opens from the menu, finds a task as one types and goes to its screen" do
    sign_in_as(create(:user, :admin))
    visit manual_path
    fill_in "Buscar en el manual", with: "abono prestamo"
    click_link "Registrar un abono a un préstamo"
    expect(page).to have_css("h1", text: "Registrar un abono a un préstamo")
    expect(page).to have_text("L 8,750.00")
    click_link "Abrir la pantalla"
    expect(page).to have_current_path(loans_loans_path)
  end
end
