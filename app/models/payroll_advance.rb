# An advance given to a worker of a farm's payroll (plan maestro 2.1,
# Fernando 2026-12-04: «de la misma manera» as the Planilla interna,
# StaffAdvance): money that leaves an account on its day, taken off in full
# from the payment of the period that holds that day (PayrollPaymentIssuer).
# It cannot fall in a period already paid; once taken off it stays
# (removing the payment frees it again). A person working in several roles
# has it taken off once, from what all their roles earned.
class PayrollAdvance < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include DayLock
  live_updates :finance
  locks_day :given_on, free: %w[payroll_payment_id]

  belongs_to :payroll
  belongs_to :member, class_name: "PayrollMember", foreign_key: :payroll_member_id, inverse_of: :advances
  belongs_to :money_account
  belongs_to :payment, class_name: "PayrollPayment", foreign_key: :payroll_payment_id, optional: true, inverse_of: :advances
  belongs_to :created_by, class_name: "User"

  normalizes :observations, with: FieldFormats::STRIP

  validates :given_on, presence: true
  validates :amount, numericality: { greater_than: 0, less_than: Payroll::MAX_AMOUNT }
  validates :payment_method, inclusion: { in: Invoice::PAYMENT_METHODS }
  validates :observations, length: { maximum: 500 }
  validate :member_of_payroll, if: :will_save_change_to_payroll_member_id?
  validate :within_an_unpaid_period, if: -> { new_record? || will_save_change_to_given_on? }
  validate :money_account_active, if: :will_save_change_to_money_account_id?

  before_destroy :ensure_not_taken_off, prepend: true

  scope :newest_first, -> { order(given_on: :desc, id: :desc) }
  scope :pending, -> { where(payroll_payment_id: nil) }

  def display_number = format("%04d", id)
  def audit_label = "#{self.class.model_name.human} #{display_number} · #{member&.full_name} · #{payroll&.audit_label}"
  def human_payment_method = Invoice.human_attribute_name("payment_method/#{payment_method}")
  def taken_off? = payroll_payment_id.present?
  def period = payroll&.period_containing(given_on)

  private
    def member_of_payroll
      return unless member

      if member.payroll_id != payroll_id
        errors.add(:member, :other_payroll)
      elsif !member.active?
        errors.add(:member, :inactive)
      end
    end

    def within_an_unpaid_period
      return unless payroll && given_on

      if period.nil?
        errors.add(:given_on, :outside_payroll)
      elsif payroll.payments.exists?(period_starts_on: period.starts_on)
        errors.add(:given_on, :in_paid_period)
      end
    end

    def money_account_active
      errors.add(:money_account, :inactive) if money_account && !money_account.active?
    end

    def ensure_not_taken_off
      return unless taken_off?

      errors.add(:base, :taken_off)
      throw :abort
    end
end
