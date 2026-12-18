# A purchase of supplies into the inventory (Fernando, 2026-11-12): one
# invoice of the supplier, with one or more supplies (lines, Fernando,
# 2026-11-13), and optionally the photo or PDF of that invoice. Saving it
# registers by itself one investment of Control financiero for its total
# (its category, account and method chosen here; the invoice uploaded is
# the investment's receipt); removing it removes that investment. The
# investment is not edited apart: the entry is removed and registered
# again. Removed only while what it brought was not handed out yet (the
# supplies delivered on loans stay covered).
#
# On credit (David, 2026-12-17: «me los dieron al crédito»; Fernando: a
# payable to the supplier): no money goes out and no investment is
# registered when it comes in; it is owed to the supplier, with or without
# interest (monthly, annual or once, its rate written here;
# SupplyCreditBalance), and each payment to the supplier registers its own
# investment (SupplyCreditPayment), in the category chosen here. Removed
# only without payments.
class SupplyEntry < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  live_updates :sales, :finance, :loans

  CREDIT_INTERESTS = %w[none monthly annual once].freeze

  belongs_to :expense, autosave: true, optional: true
  # The category of the investments its payments register (on credit).
  belongs_to :finance_category, optional: true
  # Who gave it on credit (client, 2026-12-18): its interest is proposed.
  belongs_to :credit_supplier, optional: true
  has_many :credit_payments, -> { chronological }, class_name: "SupplyCreditPayment", dependent: :restrict_with_error, inverse_of: :supply_entry
  belongs_to :created_by, class_name: "User"
  has_many :lines, -> { order(:id) }, class_name: "SupplyEntryLine", dependent: :destroy, inverse_of: :supply_entry
  has_many :supplies, through: :lines
  accepts_nested_attributes_for :lines, allow_destroy: true, reject_if: :blank_line?

  # The investment's own data, asked by the entry's form, and the invoice.
  # (On credit, the category is kept on the entry: finance_category_id.)
  attr_accessor :money_account_id, :payment_method, :receipt_upload

  normalizes :payee, :receipt_number, with: ->(value) { value.squish.presence }
  normalizes :observations, with: FieldFormats::STRIP

  validates :received_on, presence: true
  validates :payee, :receipt_number, length: { maximum: 120 }
  validates :observations, length: { maximum: 500 }
  validate :lines_present
  validates :amount, numericality: { greater_than: 0, less_than: Expense::MAX_AMOUNT }, if: :kept_lines_present?
  validate :investment_valid, on: :create
  with_options if: :on_credit? do
    validates :credit_interest, inclusion: { in: CREDIT_INTERESTS }
    validates :interest_rate, numericality: { greater_than: 0, less_than: 100 }, unless: -> { credit_interest == "none" }
    validates :finance_category, presence: true
  end
  validate :investment_category, if: -> { on_credit? && will_save_change_to_finance_category_id? }

  before_validation :sum_lines
  before_validation :clear_credit, on: :create
  before_validation :build_investment, on: :create
  before_destroy :still_in_warehouse, prepend: true
  # Loaded again: the one in memory still sees this entry and would refuse.
  after_destroy { Expense.find(expense_id).destroy! if expense_id }

  scope :newest_first, -> { order(received_on: :desc, id: :desc) }
  scope :credit_unpaid, -> { where(on_credit: true, paid_off_on: nil) }

  # What the business owes its suppliers today for these entries.
  def self.credit_owed(today = Time.zone.today)
    credit_unpaid.includes(:credit_payments).sum(0.to_d) { it.credit_balance(as_of: today).total_owed }
  end

  def credit_balance(as_of: Time.zone.today) = SupplyCreditBalance.new(self, as_of:, payments: credit_payments.to_a)
  def credit_paid? = paid_off_on.present?
  def human_credit_interest = self.class.human_attribute_name("credit_interest/#{credit_interest}")
  def charges_interest? = on_credit? && credit_interest.present? && credit_interest != "none"

  def kept_lines = lines.reject(&:marked_for_destruction?)

  def audit_label = "#{self.class.model_name.human} #{id} · #{kept_lines.map { it.supply&.name }.compact.to_sentence}"

  # «Abono 10 sacos, Fungicida 5 litros».
  def summary
    kept_lines.map do |line|
      quantity = ActiveSupport::NumberHelper.number_to_rounded(line.quantity.to_d, precision: 2, strip_insignificant_zeros: true)
      I18n.t("sales.supply_entries.line", supply: line.supply&.name, quantity:, unit: line.supply&.unit)
    end.join(", ")
  end

  private
    def blank_line?(attributes)
      attributes["id"].blank? && attributes.values_at("supply_id", "quantity", "amount").all?(&:blank?)
    end

    def kept_lines_present? = kept_lines.any?

    def lines_present
      errors.add(:lines, :blank) unless kept_lines_present?
    end

    def sum_lines
      self.amount = kept_lines.sum { it.amount.to_d } if kept_lines_present?
    end

    # Cash: what is only for credit goes away; on credit, a rate only with interest.
    def clear_credit
      if on_credit?
        self.interest_rate = nil if credit_interest == "none"
      else
        self.credit_interest = nil
        self.interest_rate = nil
        self.credit_supplier = nil
      end
    end

    def investment_category
      errors.add(:finance_category_id, :inclusion) if finance_category && finance_category.kind != "investment"
    end

    def build_investment
      return if on_credit?
      return unless kept_lines_present?

      self.expense = Expense.new(kind: "investment", finance_category_id:, money_account_id:, payment_method:,
                                 spent_on: received_on, amount:, payee:, receipt_number:, created_by:, receipt_upload:,
                                 description: I18n.t("sales.supply_entries.investment", supplies: summary).truncate(200))
    end

    # The investment's errors (category, account, method, invoice) show on the entry.
    def investment_valid
      return if expense.nil? || expense.valid?

      expense.errors.each do |error|
        attribute = { category: :finance_category_id, money_account: :money_account_id }.fetch(error.attribute, error.attribute)
        attribute = :base unless respond_to?(attribute)
        errors.add(attribute, error.message)
      end
    end

    # What it brought and was already handed out on loans stays covered.
    def still_in_warehouse
      short = lines.select { |line| SupplyStock.in_warehouse(line.supply_id) - line.quantity < 0 }
      return if short.empty?

      errors.add(:base, :delivered, supplies: short.map { it.supply.name }.to_sentence)
      throw :abort
    end
end
