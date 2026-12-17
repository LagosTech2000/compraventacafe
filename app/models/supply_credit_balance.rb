# What the business owes a supplier for an entry of supplies on credit, on
# a date (Fernando, 2026-12-17: the kind of interest is chosen in the
# entry, and it may have none):
#
#   none:    nothing but the entry's total
#   monthly: principal owed × rate ÷ 100 × days ÷ 30, by day since the entry
#   annual:  principal owed × rate ÷ 100 × days ÷ 360 (12 months of 30 days)
#   once:    entry's total × rate ÷ 100, owed from the day of the entry
#
# Each stretch between payments is rounded to 2 decimals. A payment covers
# the interest owed first and the rest lowers the principal, like the
# loans (LoanBalance); each payment keeps how it was split.
class SupplyCreditBalance
  DAYS = { "monthly" => 30, "annual" => 360 }.freeze

  attr_reader :as_of, :principal_owed, :interest_owed, :principal_paid, :interest_paid

  def initialize(entry, as_of: Time.zone.today, payments: entry.credit_payments.chronological)
    @kind = entry.credit_interest.to_s
    @rate = entry.interest_rate.to_d / 100
    @principal_owed = entry.amount.to_d
    @principal_paid = @interest_paid = 0.to_d
    unpaid_interest = @kind == "once" ? (entry.amount.to_d * @rate).round(2) : 0.to_d
    last_date = entry.received_on

    payments.each do |payment|
      unpaid_interest += interest_between(last_date, payment.paid_on)
      unpaid_interest -= payment.interest_amount
      @principal_owed -= payment.principal_amount
      @interest_paid += payment.interest_amount
      @principal_paid += payment.principal_amount
      last_date = payment.paid_on
    end

    @as_of = [ as_of, last_date ].max
    @interest_owed = unpaid_interest + interest_between(last_date, @as_of)
  end

  def total_owed = principal_owed + interest_owed
  def settled? = total_owed <= 0

  # How a payment of `amount` on #as_of splits: [interest, principal].
  def split(amount)
    interest = [ amount.to_d, interest_owed ].min
    [ interest, amount.to_d - interest ]
  end

  private
    def interest_between(from, to)
      days = (to - from).to_i
      divisor = DAYS[@kind]
      return 0.to_d unless divisor && days.positive?

      (principal_owed * @rate * days / divisor).round(2)
    end
end
