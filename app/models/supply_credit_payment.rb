# A payment to the supplier of an entry of supplies on credit (Fernando,
# 2026-12-17): it pays the interest owed first and the rest lowers the
# principal (SupplyCreditBalance), never more than is owed that day, in
# date order; only the last one is removed. Like a cash entry, it registers
# by itself one investment of Control financiero for its amount, out of
# the account chosen, in the entry's category (Fernando: «pago =
# inversión»); that investment is not edited apart and goes with it.
class SupplyCreditPayment < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include DayLock
  locks_day :paid_on
  live_updates :sales, :finance

  PAYMENT_METHODS = Invoice::PAYMENT_METHODS

  belongs_to :supply_entry, inverse_of: :credit_payments
  belongs_to :expense, autosave: true
  belongs_to :created_by, class_name: "User"

  # The investment's account and the receipt, asked by the payment's form.
  attr_accessor :money_account_id, :receipt_upload

  normalizes :observations, with: FieldFormats::STRIP

  validates :paid_on, presence: true
  validates :paid_on, not_in_future: true
  validates :payment_method, inclusion: { in: PAYMENT_METHODS }
  validates :amount, numericality: { greater_than: 0, less_than: Expense::MAX_AMOUNT }
  validates :observations, length: { maximum: 500 }
  validate :entry_on_credit, :in_date_order, :within_balance, on: :create
  validate :investment_valid, on: :create

  before_validation :split, on: :create
  before_validation :build_investment, on: :create
  after_create :settle_entry
  after_destroy { supply_entry.update!(paid_off_on: nil) if supply_entry.paid_off_on }
  # Loaded again: the one in memory still sees this payment and would refuse.
  after_destroy { Expense.find(expense_id).destroy! }

  scope :chronological, -> { order(:paid_on, :id) }

  def audit_label = "#{self.class.model_name.human} · #{supply_entry&.audit_label}"
  def human_payment_method = Invoice.human_attribute_name("payment_method/#{payment_method}")
  def latest? = supply_entry.credit_payments.reload.last == self

  private
    def earlier = supply_entry.credit_payments.reject(&:new_record?)
    def balance_on_date = @balance_on_date ||= SupplyCreditBalance.new(supply_entry, as_of: paid_on, payments: earlier)

    def splittable? = supply_entry&.on_credit? && paid_on && amount.to_d.positive? && !out_of_order?

    def out_of_order?
      last = earlier.last
      (last && paid_on < last.paid_on) || paid_on < supply_entry.received_on
    end

    def split
      return unless splittable?

      self.interest_amount, self.principal_amount = balance_on_date.split(amount)
    end

    def entry_on_credit
      errors.add(:base, :not_on_credit) if supply_entry && !supply_entry.on_credit?
    end

    def in_date_order
      errors.add(:paid_on, :before_last_payment) if supply_entry&.on_credit? && paid_on && out_of_order?
    end

    def within_balance
      return unless splittable? && amount > balance_on_date.total_owed

      errors.add(:amount, :over_balance, owed: ActiveSupport::NumberHelper.number_to_currency(balance_on_date.total_owed))
    end

    def build_investment
      return unless supply_entry && amount.to_d.positive?

      self.expense = Expense.new(kind: "investment", finance_category_id: supply_entry.finance_category_id, money_account_id:, payment_method:,
                                 spent_on: paid_on, amount:, payee: supply_entry.payee, receipt_number: supply_entry.receipt_number,
                                 created_by:, receipt_upload:,
                                 description: I18n.t("sales.supply_credit_payments.investment", number: supply_entry.id, supplies: supply_entry.summary).truncate(200))
    end

    # The investment's errors (account, method, receipt) show on the payment.
    def investment_valid
      return if expense.nil? || expense.valid?

      expense.errors.each do |error|
        attribute = { money_account: :money_account_id }.fetch(error.attribute, error.attribute)
        attribute = :base unless respond_to?(attribute)
        errors.add(attribute, error.message)
      end
    end

    def settle_entry
      supply_entry.update!(paid_off_on: paid_on) if SupplyCreditBalance.new(supply_entry, as_of: paid_on, payments: supply_entry.credit_payments.reload.to_a).settled?
    end
end
