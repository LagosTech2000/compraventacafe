require "rails_helper"

RSpec.describe "Rules of a new password", type: :system do
  it "ticks each rule while typing, and unticks it when deleted" do
    user = create(:user, password_change_required: true)
    sign_in_as(user)
    expect(page).to have_css("h1", text: "Elige tu contraseña")

    rule = ->(name) { find("[data-password-rules-target='rule'][data-rule='#{name}']") }
    expect(rule.("uppercase")["data-passed"]).to eq("false")

    fill_in "Contraseña nueva", with: "Bodega"
    expect(page).to have_css("[data-rule='uppercase'][data-passed='true']")
    expect(page).to have_css("[data-rule='length'][data-passed='false']")

    fill_in "Contraseña nueva", with: "Bodega-Norte-77!"
    %w[length uppercase lowercase digit symbol].each { expect(page).to have_css("[data-rule='#{it}'][data-passed='true']") }

    find_field("Contraseña nueva").send_keys([ :control, "a" ], :backspace) # deleted by hand
    expect(page).to have_css("[data-rule='lowercase'][data-passed='false']")

    fill_in "Contraseña actual", with: AuthenticationHelpers::PASSWORD
    fill_in "Contraseña nueva", with: "Bodega-Norte-77!"
    fill_in "Confirmar contraseña", with: "Bodega-Norte-77!"
    click_on "Guardar mi contraseña"
    expect(page).to have_text("ya tienes tu contraseña nueva")
  end
end
