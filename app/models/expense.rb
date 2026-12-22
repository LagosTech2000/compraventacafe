# Money the business spends (Control financiero, Fernando, 2026-10-23): an
# expense of the day to day or an investment (vehicles, scales, land,
# machinery…), each with its category, who was paid, the account it came
# out of, its payment method and receipt number, and optionally the photo
# or PDF of the receipt (ExpenseReceipt).
class Expense < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include HasReceipt
  include DayLock
  locks_day :spent_on, free: %w[shipment_id shipment_part_id]
  live_updates :finance

  KINDS = FinanceCategory::KINDS
  MAX_AMOUNT = 100_000_000

  belongs_to :category, class_name: "FinanceCategory", foreign_key: :finance_category_id, inverse_of: :expenses
  belongs_to :money_account
  # The shipment it was a cost of (Fernando, 2026-11-12), assigned from it.
  belongs_to :shipment, optional: true
  # Of one part of a shipment sold in parts only (Fernando, 2026-12-19).
  belongs_to :shipment_part, optional: true
  before_validation { self.shipment_part_id = nil unless shipment_id }
  validate { errors.add(:shipment_part, :invalid) if shipment_part_id && shipment_part.shipment_id != shipment_id }
  # Registered by an entry of the supplies' inventory (Fernando, 2026-11-12):
  # changed or removed only through it.
  has_one :supply_entry, dependent: :restrict_with_error
  # Or a payment of supplies on credit (Fernando, 2026-12-17).
  has_one :supply_credit_payment, dependent: :restrict_with_error
  belongs_to :created_by, class_name: "User"

  normalizes :payee, :description, :receipt_number, with: ->(value) { value.squish.presence }
  normalizes :observations, with: FieldFormats::STRIP

  validates :kind, inclusion: { in: KINDS }
  validates :spent_on, presence: true
  validates :spent_on, not_in_future: true
  validates :description, presence: true, length: { maximum: 200 }
  validates :payee, :receipt_number, length: { maximum: 120 }
  validates :amount, numericality: { greater_than: 0, less_than: MAX_AMOUNT }
  validates :payment_method, inclusion: { in: Invoice::PAYMENT_METHODS }
  validates :observations, length: { maximum: 500 }
  validate :category_fits, if: -> { will_save_change_to_finance_category_id? || will_save_change_to_kind? }
  # Only expenses go to a shipment's cost (Fernando, 2026-11-12).
  validate :investment_off_shipments, if: :will_save_change_to_kind?
  validate :account_active, if: :will_save_change_to_money_account_id?

  scope :expenses, -> { where(kind: "expense") }
  scope :investments, -> { where(kind: "investment") }
  scope :newest_first, -> { order(spent_on: :desc, id: :desc) }

  def audit_label = "#{human_kind} · #{description}"
  def human_kind = self.class.human_attribute_name("kind/#{kind}")
  def human_payment_method = Invoice.human_attribute_name("payment_method/#{payment_method}")
  def investment? = kind == "investment"

  private
    def category_fits
      return unless category

      errors.add(:category, :other_kind) if category.kind != kind
      errors.add(:category, :inactive) unless category.active?
    end

    def investment_off_shipments
      errors.add(:kind, :on_shipment, number: shipment.display_number) if investment? && shipment
    end

    def account_active
      errors.add(:money_account, :inactive) if money_account && !money_account.active?
    end
end
