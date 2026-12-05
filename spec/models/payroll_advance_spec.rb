require "rails_helper"

# Advances in the farms' payrolls (plan maestro 2.1, 2026-12-04): like the
# Planilla interna's, out of an account on their day and taken off in full,
# once per person, from the payment of their period.
RSpec.describe PayrollAdvance do
  let(:user) { create(:user, :admin) }
  let(:account) { create(:money_account) }
  let(:payroll) { create(:payroll, kind: "daily", pay_frequency: "weekly", starts_on: Date.new(2026, 10, 4)) } # a Sunday
  let(:driver) { create(:payroll_role, payroll:, name: "Chofer", daily_wage: 400) }
  let(:laborer) { create(:payroll_role, payroll:, name: "Jornalero", daily_wage: 300) }
  let(:person) { create(:person, :collaborator, first_names: "Ana", last_names: "Zelaya") }
  let!(:as_driver) { create(:payroll_member, payroll:, person:, role: driver) }
  let!(:as_laborer) { create(:payroll_member, payroll:, person:, role: laborer) }
  let(:period) { payroll.periods.first }
  let(:days) { period.dates.to_a }

  def advance(amount, on: days[1], member: as_laborer)
    create(:payroll_advance, payroll:, member:, money_account: account, given_on: on, amount:, created_by: user)
  end

  def issuer(amounts = {})
    PayrollPaymentIssuer.new(payroll:, period:, user:, paid_on: period.ends_on, loan_amounts: amounts, with_loans: true,
                             money_account_id: account.id)
  end

  before do
    days.first(3).each { PayrollAttendance.create!(member: as_driver, worked_on: it, day_fraction: 1) }   # 1,200
    days[3, 2].each { PayrollAttendance.create!(member: as_laborer, worked_on: it, day_fraction: 1) }    # 600
  end

  it "takes the period's advances off once, from all the person's roles, before the loans" do
    loan = create(:loan, person:, cash_amount: 5_000, monthly_interest_rate: 0, disbursed_on: days[0] - 30)
    first = advance(1_000)
    second = advance(300, on: days[2], member: as_driver)
    later = advance(100, on: period.ends_on + 1)

    paying = issuer(loan.id => "400")
    expect(paying.advances_total_for(as_driver)).to eq(1_300)
    expect(paying.save).to be(true), paying.errors.full_messages.join
    lines = paying.payment.lines.sort_by(&:gross_amount).reverse
    expect(lines.map(&:advances_amount)).to eq([ 1_200, 100 ])
    expect(lines.map(&:loans_amount)).to eq([ 0, 400 ])
    expect(lines.map(&:net_amount)).to eq([ 0, 100 ])
    expect(paying.payment).to have_attributes(gross_total: 1_800, advances_total: 1_300, loans_total: 400, net_total: 100)
    expect([ first, second ].map { it.reload.payment }).to eq([ paying.payment ] * 2)
    expect(later.reload).not_to be_taken_off
  end

  it "does not pay the period while the advances pass what the person earned, or they earned nothing" do
    advance(1_800.01)
    paying = issuer
    expect(paying.save).to be(false)
    expect(paying.errors.full_messages.join).to include("Ana Zelaya", "L 1,800.01", "L 1,800.00")

    PayrollAdvance.delete_all
    loan = create(:loan, person:, cash_amount: 5_000, monthly_interest_rate: 0, disbursed_on: days[0] - 30)
    advance(1_000)
    expect(issuer(loan.id => "800.01").save).to be(false)

    PayrollAdvance.delete_all
    idle = create(:payroll_member, payroll:, person: create(:person, :collaborator, first_names: "Beto", last_names: "Ruiz"), role: laborer)
    advance(50, member: idle)
    paying = issuer
    expect(paying.save).to be(false)
    expect(paying.errors.full_messages.join).to include("Beto Ruiz", "no ganó nada")
  end

  it "takes out of the account on its day, and the payment only the rest" do
    advance(500)
    expect(issuer.save).to be(true)
    movements = MoneyMovements.new(range: days.first..period.ends_on).all
    expect(movements.select { it.source == "payroll_advances" }.sum(&:amount_out)).to eq(500)
    expect(movements.select { it.source == "payroll_payments" }.sum(&:amount_out)).to eq(1_300)
    expect(AccountBalance.new(as_of: period.ends_on).for(account) - account.opening_balance).to eq(-1_800)
  end

  it "frees its advances when the payment is removed, and refuses one in a paid period" do
    taken = advance(500)
    paying = issuer
    expect(paying.save).to be(true)
    expect(taken.reload).to be_taken_off
    expect(taken.destroy).to be(false)
    expect(PayrollAdvancePolicy.new(user, taken).destroy?).to be(false)

    late = build(:payroll_advance, payroll:, member: as_laborer, money_account: account, given_on: days[2])
    expect(late).not_to be_valid
    expect(late.errors[:given_on].join).to include("ya pagado")

    paying.payment.remove!
    expect(taken.reload).not_to be_taken_off
    expect(PayrollAdvancePolicy.new(user, taken).destroy?).to be(true)
  end

  it "takes only active workers of its payroll, inside its dates" do
    other = create(:payroll_member)
    expect(build(:payroll_advance, payroll:, member: other, given_on: days[1])).not_to be_valid
    outside = build(:payroll_advance, payroll:, member: as_driver, money_account: account, given_on: payroll.starts_on - 1)
    expect(outside).not_to be_valid
    expect(outside.errors[:given_on].join).to include("fuera de las fechas")
  end
end
