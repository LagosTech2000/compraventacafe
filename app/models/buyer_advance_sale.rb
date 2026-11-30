# An advance applied to a sale (Fernando, 2026-11-16: «se pueden crear
# anticipos sin asociarlos a una venta, por % igual que las facturas;
# pueden pertenecer a varias ventas»): a % of the advance, its amount
# (amount × %, the rest of the balance when it takes all that is left), on
# a day. It collects that much from the sale «con anticipo» (its
# SalePayment, which moves no money), never over what the sale is due.
# Any sale: a bank's advance pays any buyer's sales. Applied by a % or by
# an amount (Fernando, 2026-11-30: «no solo de porcentaje sino de cantidad
# también»): typed in lempiras it keeps that amount and its % follows.
# Applied or removed; only the main user changes its day and amount
# (Fernando, 2026-11-30), and its collection with it. Removing it removes
# that collection.
class BuyerAdvanceSale < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  live_updates :sales

  belongs_to :buyer_advance, inverse_of: :applications
  belongs_to :sale
  belongs_to :created_by, class_name: "User"
  has_one :payment, class_name: "SalePayment", dependent: :destroy, inverse_of: :buyer_advance_sale

  validates :applied_on, presence: true
  validates :percent, numericality: { greater_than: 0, less_than_or_equal_to: 100 }
  validates :amount, numericality: { greater_than: 0 }
  validates :sale_id, uniqueness: { scope: :buyer_advance_id }
  validate :within_advance, :within_sale, :not_before_advance, :same_buyer_or_bank, on: :create
  validate :only_main_user, :within_room, :not_before_advance, :not_before_sale, on: :update

  # Typed in lempiras (instead of a %): the amount stays and the % follows.
  attribute :requested_amount, :decimal

  before_validation :settle_amount, on: :create
  after_create :collect
  after_update :follow_collection, if: -> { saved_change_to_amount? || saved_change_to_applied_on? }
  after_commit :refresh_advance

  # The smallest step of the % field: a 0.0001 % of a big advance is more
  # than a centavo, so no % may come to exactly what a sale owes.
  PERCENT_STEP = BigDecimal("0.0001")

  # Money of a % of the advance (the rest of it when it takes all that is
  # free); over what the sale owes only by the rounding of the %, it is
  # what the sale owes (Fernando, 2026-11-29: «no me deja aplicar un
  # anticipo»).
  def self.amount_for(advance, percent, due)
    share = percent.to_d >= advance.free_percent ? advance.balance : (advance.amount * percent.to_d / 100).round(2)
    share > due && share - due <= step_amount(advance) ? due : share
  end

  # The money of the smallest step of the %, plus a centavo.
  def self.step_amount(advance) = (advance.amount * PERCENT_STEP / 100).round(2) + BigDecimal("0.01")

  # The % of the advance an amount is (at least the field's step).
  def self.percent_for(advance, amount)
    return 0.to_d unless advance.amount.to_d.positive?

    (amount.to_d * 100 / advance.amount).round(4).clamp(PERCENT_STEP, 100.to_d)
  end

  # The main user changes its day and its amount, by a % or in lempiras
  # (Fernando, 2026-11-30); its collection follows. All of it or nothing.
  def revise!(applied_on:, percent: nil, amount: nil)
    self.applied_on = applied_on
    if amount.present?
      self.amount = amount.to_d.round(2)
      self.percent = self.class.percent_for(buyer_advance, self.amount)
    elsif percent.to_d.positive?
      self.percent = percent.to_d
      share = self.percent >= self.class.percent_for(buyer_advance, advance_room) ? advance_room : (buyer_advance.amount * self.percent / 100).round(2)
      # Over what the sale may take only by the rounding of the %: that.
      self.amount = share > sale_room && share - sale_room <= self.class.step_amount(buyer_advance) ? sale_room : share
    else
      self.amount = 0
    end
    transaction { save! }
  end

  # What it may take: what is free of the advance and what the sale owes,
  # each with what it took itself.
  def advance_room = (buyer_advance.balance + amount_in_database.to_d).round(2)
  def sale_room = (sale.balance_due + amount_in_database.to_d).round(2)

  def audit_label = "#{buyer_advance&.audit_label} → #{I18n.t("sales.sales.show.title", number: sale&.display_number)}"
  def percent_text = ActiveSupport::NumberHelper.number_to_percentage(percent, precision: 2, strip_insignificant_zeros: true)

  private
    # Its share of the advance; all of what is left when it takes the rest;
    # what the sale owes when the % only rounds over it.
    def settle_amount
      return unless buyer_advance && sale

      if requested_amount.present?
        self.amount = requested_amount.to_d.round(2)
        self.percent = self.class.percent_for(buyer_advance, amount) if amount.positive?
      elsif percent.to_d.positive?
        self.amount = self.class.amount_for(buyer_advance, percent, sale.balance_due)
      end
    end

    def within_advance
      return unless buyer_advance && percent.to_d.positive?

      free = buyer_advance.free_percent
      errors.add(:percent, :over_advance, free: ActiveSupport::NumberHelper.number_to_percentage(free, precision: 2, strip_insignificant_zeros: true)) if percent.to_d > free
      errors.add(:amount, :over_advance_balance, balance: ActiveSupport::NumberHelper.number_to_currency(buyer_advance.balance)) if amount.to_d > buyer_advance.balance
    end

    def only_main_user
      errors.add(:base, :closed) unless Current.unlocked?
    end

    def within_room
      return unless buyer_advance && sale && amount.to_d.positive?

      errors.add(:base, :sale_voided) if sale.voided?
      errors.add(:amount, :over_advance_balance, balance: ActiveSupport::NumberHelper.number_to_currency(advance_room)) if amount > advance_room
      errors.add(:amount, :over_sale, balance: ActiveSupport::NumberHelper.number_to_currency(sale_room)) if amount > sale_room
    end

    def not_before_sale
      errors.add(:applied_on, :before_sale) if sale && applied_on && applied_on < sale.sold_on
    end

    # Its collection «con anticipo» takes the new amount and day.
    def follow_collection
      payment&.update!(amount:, paid_on: applied_on)
    end

    def within_sale
      return unless sale && amount.to_d.positive?

      errors.add(:base, :sale_voided) if sale.voided?
      errors.add(:amount, :over_sale, balance: ActiveSupport::NumberHelper.number_to_currency(sale.balance_due)) if amount > sale.balance_due
    end

    def not_before_advance
      errors.add(:applied_on, :before_advance) if buyer_advance && applied_on && applied_on < buyer_advance.received_on
    end

    # The collection «con anticipo»: its errors (a date before the sale or
    # its last collection) stop the application.
    def collect
      collection = SalePayment.new(sale:, buyer_advance_sale: self, amount:, paid_on: applied_on, payment_method: SalePayment::ADVANCE,
                                   created_by:, observations: I18n.t("sales.buyer_advance_sales.collection", number: buyer_advance.display_number))
      return if collection.save

      collection.errors.each { |error| errors.add(:base, error.full_message) }
      raise ActiveRecord::RecordInvalid, self
    end

    def refresh_advance
      BuyerAdvance.find_by(id: buyer_advance_id)&.refresh_status!
    end

    # A buyer's advance pays only its own sales; a bank's, any (Fernando, 2026-11-29).
    def same_buyer_or_bank
      return unless buyer_advance && sale
      return if buyer_advance.buyer_id == sale.buyer_id || buyer_advance.buyer&.bank?

      errors.add(:base, :other_buyer, buyer: buyer_advance.buyer.name)
    end
end
