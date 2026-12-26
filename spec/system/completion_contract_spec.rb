require "rails_helper"

# Signing on the screen, and the pause reaching an open page on its own
# (Fernando, 2026-12-24 and 26).
RSpec.describe "Completion contract", type: :system do
  def draw_signature
    page.execute_script("document.querySelector('canvas').scrollIntoView({ block: 'center' })")
    box = page.evaluate_script("(() => { const r = document.querySelector('canvas').getBoundingClientRect(); return [r.left, r.top, r.height] })()")
    mouse = page.driver.browser.mouse
    mouse.move(x: box[0] + 30, y: box[1] + (box[2] * 0.7)).down
    12.times { |i| mouse.move(x: box[0] + 30 + (i * 18), y: box[1] + (box[2] * (i.even? ? 0.25 : 0.8))) }
    mouse.up
  end

  it "opens for its signer, who signs and goes on" do
    signer = create(:user, :admin)
    sign_in_as(signer)
    contract = create(:completion_contract, signer:, active: true)
    visit root_path
    expect(page).to have_current_path(completion_contract_path)
    fill_in "Nombre completo", with: "Persona Demo"
    fill_in "DNI", with: "0000111122222"
    check "Leí el contrato completo, estoy conforme", allow_label_click: true
    click_on "Continuar a firmar"
    expect(page).to have_button("Firmar contrato", disabled: true)
    draw_signature
    accept_confirm { click_on "Firmar contrato" }
    expect(page).to have_text("Siguiente paso: el pago")
    expect(contract.reload).to be_client_signed
  end

  it "pauses an open page and opens it again on its own" do
    sign_in_as(create(:user))
    expect(page).to have_css("turbo-cable-stream-source[connected]", visible: :all)
    ControlSetting.current.update!(paused_at: Time.current)
    expect(page).to have_text("El sistema está en pausa")
    expect(page).to have_css("turbo-cable-stream-source[connected]", visible: :all)
    ControlSetting.current.update!(paused_at: nil)
    expect(page).to have_current_path(root_path)
  end
end
