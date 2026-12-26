require "rails_helper"

# The manual's tasks: whole, pointing to what exists, and with examples
# whose figures are the ones the system would calculate.
RSpec.describe ManualTask do
  include ActiveSupport::Testing::TimeHelpers

  def task(key) = described_class.all.find { it.key == key }

  # The result of a line of «Las cuentas del ejemplo», as a number.
  def result(key, line)
    _, _, text = task(key).sums.find { |what, _, _| what == line } || raise("#{key} has no «#{line}»")
    BigDecimal(text.tr("−", "-").gsub(/[^\d.\-]/, ""))
  end

  # A sum as written («(12,100 − 100) × 88 %»), worked out; nil when it has words.
  def worked_out(how)
    return if how.include?("más el centavo")

    sum = how.split(", ").first.delete(",").gsub(/L |sacos contados|sacos|libras?|lb|QQ|días|=.*/, "").gsub("½", "0.5").tr("×÷−", "*/-")
    sum = sum.gsub(/([\d.]+)\s*%/) { "(#{$1}/100)" }.gsub(/\d+(\.\d+)?/) { "BigDecimal('#{it}')" }
    return unless sum.gsub(/BigDecimal\('[\d.]+'\)/, "").match?(%r{\A[\s()*/+-]*\z})

    eval(sum) # rubocop:disable Security/Eval -- only figures and operators, checked above
  end

  it "has every text, a section of the manual, guides and a screen that exist" do
    described_class.all.each do |task|
      expect([ task.title, task.summary, task.story ]).to all(be_present), task.key
      expect(task.steps.size).to be >= 3, task.key
      expect(task.done).to be_present, task.key
      expect(task.problems).to be_present, task.key
      expect(Manual::SECTIONS).to include(task.section)
      expect(task.guides.map(&:title)).to all(be_present)
      expect(Rails.application.routes.url_helpers.public_send(task.route)).to start_with("/")
      expect(task.entry.needs.keys - [ :admin ] - Permission.new.then { AppModule::KEYS + AppModule::KEYS.flat_map { |key| AppModule.submodules(key).map { |sub| "#{key}.#{sub}" } } })
        .to be_empty, task.key
    end
    expect(described_class.all.map(&:key)).to match_array(I18n.t("manual.tasks").keys.map(&:to_s))
  end

  it "adds up in every example" do
    wrong = described_class.all.flat_map do |task|
      task.sums.filter_map do |what, how, text|
        value = worked_out(how) or next
        value *= 100 if text.include?("%")
        "#{task.key}: #{what} = #{value.to_f}, dice #{text}" if (value - result(task.key, what)).abs > BigDecimal("0.0051")
      end
    end
    expect(wrong).to be_empty, wrong.join("\n")
  end

  it "only quotes buttons and labels the interface has" do
    shown = []
    collect = ->(node, top) do
      node.each { |key, value| value.is_a?(Hash) ? collect.(value, false) : shown << value if !(top && %i[help_guides manual].include?(key)) }
    end
    collect.(I18n.t(".", locale: :es), true)
    # What a person types, a page's own question, and buttons written by Rails.
    typed = [ "Rosa", "Crear Compra", "Restado por daño", "Préstamo tipo intermediario", "¿y cuánto voy a pagar?", "aporte de la dueña", "Cobros del lunes" ]
    known = shown.flatten.grep(String) + described_class.all.map(&:title) + typed
    missing = described_class.all.flat_map { |task| (task.text.scan(/«([^»]+)»/).flatten.uniq - known).map { "#{task.key}: #{it}" } }
    expect(missing).to be_empty, missing.join("\n")
  end

  it "has no real person: every name of the examples is «Ejemplo»" do
    people = described_class.all.flat_map { |task| task.data.map(&:last) + [ task.story ] }.join(" ").scan(/(?:Rosa|Carlos|Ana|Mario|Pedro|Luis|María|José|Julia) \p{Lu}\p{L}+/)
    expect(people).to be_present
    expect(people).to all(end_with("Ejemplo"))
  end

  describe "figures of the examples, against the system" do
    it "buys coffee like PurchaseCalculation" do
      plain = PurchaseCalculation.new(coffee_state: "wet_parchment", gross_weight: 1_650, humidity_percent: 51, damage_percent: 0, price_per_pound: 30)
      expect(plain).to have_attributes(tare: result("purchase_and_pay", "Tara"), net_weight: result("purchase_and_pay", "Peso neto"), total: result("purchase_and_pay", "Total a pagar"))
      expect(plain.quintals.round(2)).to eq(result("purchase_and_pay", "Quintales"))

      damaged = PurchaseCalculation.new(coffee_state: "dry_parchment", gross_weight: 990, humidity_percent: 12, damage_percent: 2, price_per_pound: 45)
      expect(damaged).to have_attributes(damage_weight: result("damaged_coffee", "Restado por daño"), damage_amount: result("damaged_coffee", "Valor de lo restado"),
                                         net_weight: result("damaged_coffee", "Peso neto"), total: result("damaged_coffee", "Total a pagar"))

      cherry = PurchaseCalculation.new(coffee_state: "cherry", gross_weight: 900, yield_factor: 0.186, counted_sacks: 6, price_per_pound: 30)
      expect(cherry).to have_attributes(net_weight: result("cherry_by_weighings", "Peso neto"), total: result("cherry_by_weighings", "Total a pagar"))
    end

    it "charges interest like LoanBalance" do
      owed = ->(principal, rate, days) do
        loan = build(:loan, cash_amount: principal, principal:, monthly_interest_rate: rate, disbursed_on: Date.new(2026, 9, 1), due_on: Date.new(2026, 12, 1))
        LoanBalance.new(loan, as_of: Date.new(2026, 9, 1) + days, payments: [])
      end
      expect(owed.(10_000, 5, 90)).to have_attributes(interest_owed: result("cash_loan", "Interés de 90 días, sin abonos"), total_owed: result("cash_loan", "Pagaría a los 90 días"))
      expect(owed.(10_500, 3, 30).interest_owed).to eq(result("supplies_loan", "Interés de 30 días"))
      expect(owed.(10_000, 5, 45).split(2_000)).to eq([ result("loan_payment", "Interés a la fecha"), result("loan_payment", "Va a capital") ])
      expect(owed.(8_750, 5, 30).total_owed).to eq(result("settle_loan", "Total para saldar"))
      expect(owed.(5_000, 4, 60).total_owed).to eq(result("simulate_loan", "Pagaría"))
    end

    it "weighs and sells like a shipment" do
      shipment = create(:shipment, origin_gross_weight: 12_100, origin_sacks: 100, origin_humidity_percent: 12, origin_damage_percent: 0)
      shipment.update!(receiving: true, received_on: Time.zone.today, weight_note_number: "1", destination_gross_weight: 12_000, destination_sacks: 100,
                       destination_humidity_percent: 12, destination_damage_percent: 0)
      expect(shipment.origin_net_weight).to eq(result("dispatch_truck", "Peso neto local"))
      expect(shipment.destination_net_weight).to eq(result("weigh_and_sell", "Peso neto del comprador"))
      expect((shipment.destination_net_weight / 120 * 3_600).round(2)).to eq(result("weigh_and_sell", "Total de la venta"))
    end

    it "pays payrolls by day, by can, by task and in two roles like PayrollCalculation" do
      start = Date.new(2026, 9, 6)
      gross = ->(payroll) { payroll.calculation(payroll.period_containing(start)).lines.to_h { [ it.member.id, it.gross_amount ] } }
      work = ->(member, days) { days.each_with_index { |fraction, index| PayrollAttendance.create!(member:, worked_on: start + index, day_fraction: fraction) } }

      daily = create(:payroll, starts_on: start, overtime_hour_rate: 50)
      role = create(:payroll_role, payroll: daily, daily_wage: 300)
      pedro, luis = Array.new(2) { create(:payroll_member, payroll: daily, role:) }
      work.(pedro, [ 1, 1, 1, 1, 1, 0.5 ])
      work.(luis, [ 1 ] * 6)
      PayrollOvertime.create!(member: pedro, period_starts_on: daily.period_containing(start).starts_on, hours: 2)
      expect(gross.(daily)).to eq(pedro.id => result("attendance_and_pay", "Gana Pedro"), luis.id => result("attendance_and_pay", "Gana Luis"))

      harvest = create(:payroll, kind: "harvest", can_price: 60, starts_on: start)
      maria = create(:payroll_member, payroll: harvest)
      jose = create(:payroll_member, payroll: harvest, role: create(:payroll_role, payroll: harvest, daily_wage: 400))
      [ 6.5, 7, 5.25, 7, 6.75 ].each_with_index { |cans, index| HarvestEntry.create!(member: maria, worked_on: start + index, cans:) }
      work.(jose, [ 1 ] * 6)
      expect(gross.(harvest)).to eq(maria.id => result("harvest_payroll", "Gana María"), jose.id => result("harvest_payroll", "Gana José"))

      by_task = create(:payroll, kind: "task", starts_on: start)
      members = create_list(:payroll_member, 3, payroll: by_task)
      job = by_task.tasks.create!(name: "Chapia", pricing: "fixed", amount: 1_000, completed_on: start, member_ids: members.map(&:id))
      first, other = result("task_payroll", "Le toca al primero"), result("task_payroll", "Le toca a los otros dos")
      expect(job.shares.values).to eq([ first, other, other ])
    end

    it "pays the business's own payroll like StaffPaymentIssuer" do
      travel_to(Date.new(2026, 10, 20)) do
        account = create(:money_account, opening_balance: 50_000)
        member = create(:staff_member, role: create(:staff_role, salary: 12_000, overtime_hour_rate: 60), starts_on: Date.new(2026, 10, 1))
        period = member.period_to_pay
        period.dates.each { member.attendances.create!(worked_on: it, day_fraction: 1) }
        create(:staff_advance, member:, given_on: Date.new(2026, 10, 10), amount: 1_000, money_account: account)
        issuer = StaffPaymentIssuer.new(member: member.reload, period:, user: create(:user), payment_method: "cash", money_account_id: account.id,
                                        paid_on: Time.zone.today, overtime_hours: "4", extra_bonus: "500", extra_bonus_reason: "Bono")
        expect(issuer.call).to be(true)
        expect(StaffPayment.last).to have_attributes(salary: result("staff_payday", "Salario de la quincena"), net_total: result("staff_payday", "Se le entrega"))
      end
    end
  end
end
