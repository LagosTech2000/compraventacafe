# The «Anticipos» tab of a farm's payroll: by date, worker and whether it
# was already taken off a payment.
class PayrollAdvanceFilter < ListFilter
  STATUSES = %w[pending taken_off].freeze

  field :from, :date
  field :to, :date
  field :q, :text
  field :status, :choice, in: STATUSES

  sorts given_on: "payroll_advances.given_on", member: { sql: text("people.last_names", "people.first_names"), joins: { member: :person } },
        amount: "payroll_advances.amount", payment_method: "payroll_advances.payment_method",
        status: "(payroll_advances.payroll_payment_id IS NOT NULL)"

  def apply(scope)
    scope = scope.where(given_on: from..) if from
    scope = scope.where(given_on: ..to) if to
    scope = scope.joins(member: :person).where("people.first_names || ' ' || people.last_names ILIKE ?", like(q)) if q
    scope = status == "pending" ? scope.pending : scope.where.not(payroll_payment_id: nil) if status
    scope.includes(:money_account, :payment, member: [ :person, :role ]).newest_first
  end
end
