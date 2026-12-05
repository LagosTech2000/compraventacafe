require "rails_helper"

# «Dar anticipo» in a farm's payroll (plan maestro 2.1, 2026-12-04).
RSpec.describe "Farms payroll advances" do
  let(:admin) { create(:user, :admin) }
  let(:today) { Time.zone.today }
  let(:payroll) { create(:payroll, starts_on: today - 10, ends_on: today + 30) }
  let!(:member) { create(:payroll_member, payroll:) }
  let(:account) { create(:money_account) }

  before { sign_in admin }

  it "gives an advance from the modal, opens its receipt and lists it in its tab" do
    get new_farms_payroll_advance_path(payroll, member_id: member.id), headers: { "Turbo-Frame" => "modal" }
    expect(response.body).to include("Dar un anticipo")
    expect(response.body).to match(/<option selected="selected" value="#{member.id}">/)

    params = { payroll_advance: { payroll_member_id: member.id, given_on: today, amount: "750", payment_method: "cash",
                                  money_account_id: account.id, observations: "Para medicina" } }
    expect { post farms_payroll_advances_path(payroll), params:, headers: { "Turbo-Frame" => "modal" } }.to change(PayrollAdvance, :count).by(1)
    advance = PayrollAdvance.last
    expect(advance).to have_attributes(amount: 750, member:, created_by: admin)
    expect(response.body).to include(CGI.escapeHTML(farms_payroll_path(payroll, tab: "advances", receipt_advance: advance.id)))

    get farms_payroll_path(payroll, tab: "advances", receipt_advance: advance.id)
    expect(response.body).to include("Anticipos", "Por descontar", "L 750.00", farms_payroll_advance_path(payroll, advance))

    get farms_payroll_advance_path(payroll, advance)
    expect(response.body).to include("Recibo de anticipo", "ORIGINAL", "COPIA", "Firma de quien recibe", "Para medicina")
  end

  it "says what is missing in Spanish and removes a pending advance" do
    post farms_payroll_advances_path(payroll), params: { payroll_advance: { payroll_member_id: member.id, given_on: today, amount: "0",
                                                                            payment_method: "cash", money_account_id: account.id } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("Monto")

    advance = create(:payroll_advance, payroll:, member:, given_on: today)
    expect { delete farms_payroll_advance_path(payroll, advance) }.to change(PayrollAdvance, :count).by(-1)
  end

  it "shows the advances on the pay form and the pay sheet" do
    period = payroll.periods.first
    PayrollAttendance.create!(member:, worked_on: period.starts_on, day_fraction: 1)
    create(:payroll_advance, payroll:, member:, given_on: period.starts_on, amount: 100)

    get new_farms_payroll_payment_path(payroll, period: period.to_param)
    expect(response.body).to include("Anticipos", "data-advances=\"100.0\"", "− L 100.00")

    post farms_payroll_payments_path(payroll, period: period.to_param), params: { payroll_payment_issuer: { paid_on: period.ends_on, money_account_id: account.id } }
    expect(response).to have_http_status(:redirect), response.body[/flash-alert.*?<\/div>|form-errors.*?<\/ul>/m]
    payment = payroll.payments.reload.last
    expect(payment).to have_attributes(advances_total: 100, net_total: 200)
    get farms_payroll_payment_path(payroll, payment)
    expect(response.body).to include("Anticipos", "− L 100.00")
  end

  it "lets give advances only to who registers in Planillas", :all_records do
    reader = create(:user)
    create(:permission, user: reader, module_key: "farms", submodule_key: "payrolls", can_read: true)
    sign_in reader
    get farms_payroll_path(payroll, tab: "advances")
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(new_farms_payroll_advance_path(payroll))
    post farms_payroll_advances_path(payroll), params: { payroll_advance: { payroll_member_id: member.id, given_on: today, amount: "5",
                                                                            payment_method: "cash", money_account_id: account.id } }
    expect(PayrollAdvance.count).to eq(0)
  end
end
