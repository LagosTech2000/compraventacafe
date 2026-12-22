require "rails_helper"

# Control financiero on screen: the account suggested by the payment method
# (money_account_controller.js), in its own forms and in other modules'.
RSpec.describe "Finance screens", type: :system do
  let(:user) { create(:user, :admin) }
  let!(:box) { create(:money_account, name: "Caja de la bodega", default_for: %w[cash]) }
  let!(:bank) { create(:money_account, name: "Banco Atlántida", kind: "bank", default_for: %w[transfer check]) }

  before { sign_in_as(user) }

  it "suggests the account of the payment method until one is picked by hand" do
    create(:finance_category, name: "Transporte")
    visit new_finance_expense_path
    expect(page).to have_select("expense_money_account_id", selected: "Caja de la bodega")
    select "Transferencia", from: "expense_payment_method"
    expect(page).to have_select("expense_money_account_id", selected: "Banco Atlántida")

    select "Caja de la bodega", from: "expense_money_account_id"
    select "Cheque", from: "expense_payment_method"
    expect(page).to have_select("expense_money_account_id", selected: "Caja de la bodega")

    fill_in "expense_description", with: "Diésel del camión"
    select "Transporte", from: "expense_finance_category_id"
    fill_in "expense_amount", with: "1200"
    click_button "Registrar gasto"
    confirm_payment
    expect(page).to have_text("Gasto registrado")
    expect(Expense.last).to have_attributes(money_account: box, payment_method: "check")
  end

  it "makes «Préstamos» go alone on the account, and starts the loans and their payments with that account" do
    visit new_finance_money_account_path
    fill_in "money_account_name", with: "Cuenta de préstamos"
    fill_in "money_account_opening_balance", with: "0"
    check "default_for_cash"
    check "default_for_loans"
    expect(page).to have_unchecked_field("default_for_cash")
    check "default_for_transfer"
    expect(page).to have_unchecked_field("default_for_loans")
    check "default_for_loans"
    click_button "Crear Cuenta"
    expect(page).to have_text("Cuenta de préstamos")
    account = MoneyAccount.find_by!(name: "Cuenta de préstamos")
    expect(account.default_for).to eq(%w[loans])

    create(:permission, user:, module_key: "loans", can_read: true, can_create: true)
    loan = create(:loan, cash_amount: 500)
    visit new_loans_loan_payment_path(loan)
    expect(page).to have_select("loan_payment_money_account_id", selected: "Cuenta de préstamos")
    select "Efectivo", from: "loan_payment_payment_method"
    expect(page).to have_select("loan_payment_money_account_id", selected: "Cuenta de préstamos")
  end

  it "filters what is without an account by an amount as it is typed, and gives a category only where it applies" do
    small = create(:loan, cash_amount: 300)
    create(:loan, cash_amount: 900)
    expense = create(:payroll_expense, amount: 450, description: "Diésel")
    fuel = create(:expense_category, name: "Combustible")
    visit finance_consolidation_path
    expect(page).to have_text("3 movimientos sin cuenta")

    fill_in "amount_max", with: "500"
    expect(page).to have_text("2 movimientos sin cuenta")
    expect(page).to have_css(".chip-filter", text: "Hasta L 500")

    check "Préstamo #{small.id}"
    check "Diésel"
    select "Combustible", from: "category_id"
    accept_confirm { click_button "Asignar a los marcados" }
    expect(page).to have_text("1 movimiento quedó en la categoría Combustible.")
    expect(expense.reload.category).to eq(fuel)
  end

  it "marks movements without an account and gives them one" do
    loans = create_list(:loan, 2, cash_amount: 500)
    visit finance_consolidation_path
    expect(page).to have_button("Asignar a los marcados", disabled: true)
    check "Marcar todos"
    expect(page).to have_text("2 marcados")
    select "Banco Atlántida", from: "account_id"
    accept_confirm { click_button "Asignar a los marcados" }
    expect(page).to have_text("Se asignó la cuenta a 2 movimientos.")
    expect(loans.map { it.reload.money_account }).to all(eq(bank))
  end

  it "shows the accounts as cards in their bank's colors that open their detail, and picks the bank or types another" do
    create(:money_account, name: "Cheques", kind: "bank", bank_key: "ficohsa", account_number: "2100 4455 1234")
    visit finance_money_accounts_path
    expect(page).to have_css(".bank-card-ficohsa", text: "•••• 1234")
    expect(page).to have_css(".bank-card-cash", text: "Caja de la bodega")
    # The cash box first (the most used), and every card as wide as the detail's.
    expect(all(".bank-card").first[:class]).to include("bank-card-cash")
    width = ->(selector) { page.evaluate_script("document.querySelector('#{selector}').getBoundingClientRect().width") }
    page.current_window.resize_to(1440, 1000)
    list_width = width.(".bank-card-ficohsa")
    find(".bank-card-ficohsa").click
    expect(page).to have_css("h1", text: "Cheques")
    expect(page).to have_text("Datos de la cuenta")
    expect(width.(".bank-card-ficohsa")).to eq(list_width)
    expect(list_width).to eq(416) # 26rem

    visit new_finance_money_account_path
    expect(page).to have_no_field("money_account_bank_key")
    fill_in "money_account_name", with: "Ahorros"
    select "Banco", from: "money_account_kind"
    select "BAC Honduras", from: "money_account_bank_key"
    expect(page).to have_no_field("money_account_bank_name")
    select "Otro banco (escribirlo)", from: "money_account_bank_key"
    fill_in "money_account_bank_name", with: "Banpaís"
    click_button "Crear Cuenta"
    expect(page).to have_text("Cuenta registrada")
    expect(MoneyAccount.find_by(name: "Ahorros")).to have_attributes(bank_key: "other", bank_name: "Banpaís")
  end

  it "suggests the account when paying an invoice" do
    invoice = create(:invoice)
    visit trading_invoice_path(invoice)
    click_link "Registrar pago/abono"
    select "Transferencia", from: "invoice_payment_payment_method"
    expect(page).to have_select("invoice_payment_money_account_id", selected: "Banco Atlántida")
  end

  # A phone's photo as the receipt (Fernando, 2026-11-18): shrunk in the
  # browser so it fits the 1 MB limit (receipt_input_controller.js).
  it "shrinks a big photo of the receipt before sending it" do
    photo = Rails.root.join("tmp/receipt-photo.png")
    File.binwrite(photo, big_png(2400, 1800))
    expect(File.size(photo)).to be > 1.megabyte
    create(:finance_category, name: "Transporte")
    visit new_finance_expense_path
    fill_in "expense_description", with: "Diésel con foto"
    select "Transporte", from: "expense_finance_category_id"
    fill_in "expense_amount", with: "500"
    attach_file "expense_receipt_upload", photo
    expect(page).to have_css("#expense_receipt_upload[data-shrunk='true']")
    click_button "Registrar gasto"
    confirm_payment
    expect(page).to have_text("Gasto registrado")
    receipt = Expense.last.receipt
    expect(receipt).to have_attributes(content_type: "image/jpeg")
    expect(receipt.byte_size).to be < 1.megabyte
  ensure
    FileUtils.rm_f(photo)
  end

  # «Tomar foto» (Fernando, 2026-11-22): the camera's picture goes into the
  # receipt's field, shrunk, and the camera's input is never sent.
  it "takes the receipt's photo with the camera" do
    photo = Rails.root.join("tmp/receipt-camera.png")
    File.binwrite(photo, big_png(2400, 1800))
    create(:finance_category, name: "Transporte")
    visit new_finance_expense_path
    expect(page).to have_button("Tomar foto")
    expect(page).to have_css("input[data-receipt-camera][capture='environment']:not([name])", visible: :hidden)
    fill_in "expense_description", with: "Diésel desde la cámara"
    select "Transporte", from: "expense_finance_category_id"
    fill_in "expense_amount", with: "500"
    find("input[data-receipt-camera]", visible: :hidden).attach_file(photo, make_visible: true)
    expect(page).to have_css("#expense_receipt_upload[data-shrunk='true']")
    click_button "Registrar gasto"
    confirm_payment
    expect(page).to have_text("Gasto registrado")
    expect(Expense.last.receipt).to have_attributes(content_type: "image/jpeg")
  ensure
    FileUtils.rm_f(photo)
  end

  # A noisy RGB picture (does not compress), as a PNG.
  def big_png(width, height)
    chunk = ->(type, data) { [ data.bytesize ].pack("N") + type + data + [ Zlib.crc32(type + data) ].pack("N") }
    random = Random.new(1)
    rows = Array.new(height) { "\x00".b + random.bytes(width * 3) }.join
    "\x89PNG\r\n\x1a\n".b + chunk.("IHDR", [ width, height, 8, 2, 0, 0, 0 ].pack("NNCCCCC")) + chunk.("IDAT", Zlib::Deflate.deflate(rows, Zlib::BEST_SPEED)) + chunk.("IEND", "")
  end
end
