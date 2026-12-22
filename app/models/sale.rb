# A sale of coffee to a buyer (Fernando, 2026-10-23): shipments of that
# buyer already weighed at destination (SaleLine), charged on the buyer's
# net weight, by the pound or by the quintal (120 lb unless the sale says
# otherwise, quintal_pounds). Made with
# SaleIssuer; weights and total are kept as they were then.
#
# Collected in payments (SalePayment), like the invoices: pending, partial,
# paid. The buyer's settlement (buyer_total, with its reason) is what the
# buyer says it pays per its own liquidation; once entered, it is what is
# collected (amount_due) instead of the total. Voided (only without
# payments) its shipments are free for another sale, and its lines stay as
# a record.
#
# Only the main user edits it (Fernando, 2026-11-30, #revise!): its date,
# price, document, observations and shipments; everybody else corrects it
# by removing its payments (the latest first) and voiding it (Fernando,
# 2026-11-18). A data-maintenance task works its lines out again
# (#recalculate_weights!). One edited may show as overpaid.
class Sale < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include DayLock
  # Its local net follows a shipment sold in parts on an open day (Fernando, 2026-12-19).
  locks_day :sold_on, free: %w[payment_status payment_method paid_on origin_net_weight]
  live_updates :sales

  NUMBERING_LOCK_KEY = 7_301_003
  PRICE_UNITS = %w[pound quintal].freeze
  # A sale's quintal: 120 lb by default, editable per sale (Fernando,
  # 2026-10-25; it was a fixed 100 lb). Each sale keeps its own.
  QUINTAL_POUNDS = 120
  PAYMENT_STATUSES = Invoice::PAYMENT_STATUSES
  UNPAID_STATUSES = Invoice::UNPAID_STATUSES
  FILTER_STATUSES = [ "unpaid", *PAYMENT_STATUSES, "voided" ].freeze

  belongs_to :buyer
  belongs_to :created_by, class_name: "User"
  belongs_to :voided_by, class_name: "User", optional: true
  has_many :lines, -> { order(:id) }, class_name: "SaleLine", dependent: :restrict_with_error, inverse_of: :sale
  has_many :shipments, through: :lines
  # Saved on their own (SalePayment validates itself): one being typed never
  # stops the sale from refreshing its status.
  has_many :payments, -> { in_order }, class_name: "SalePayment", dependent: :restrict_with_error, inverse_of: :sale, validate: false
  # Advances applied to it (Fernando, 2026-11-16).
  has_many :advance_applications, class_name: "BuyerAdvanceSale", dependent: :restrict_with_error

  normalizes :buyer_document_number, :void_reason, :buyer_total_reason, with: ->(value) { value.squish.presence }
  normalizes :observations, with: FieldFormats::STRIP

  validates :sold_on, presence: true
  validates :sold_on, not_in_future: true
  validate :sold_after_arrival, if: -> { new_record? || will_save_change_to_sold_on? || @revising }
  validates :coffee_state, inclusion: { in: Purchase::COFFEE_STATES }
  validates :price_unit, inclusion: { in: PRICE_UNITS }
  validates :unit_price, numericality: { greater_than: 0, less_than: 10_000_000 }
  validates :quintal_pounds, numericality: { greater_than: 0, less_than: 1_000 }
  validates :payment_status, inclusion: { in: PAYMENT_STATUSES }
  validates :payment_method, inclusion: { in: SalePayment::METHODS }, allow_nil: true
  validates :buyer_document_number, length: { maximum: 60 }
  validates :void_reason, length: { maximum: 200 }
  validates :observations, length: { maximum: 500 }
  validates :buyer_total, numericality: { greater_than: 0, less_than: 1_000_000_000 }, allow_nil: true
  validates :buyer_total_reason, length: { maximum: 200 }
  validates :buyer_total_reason, presence: true, if: -> { buyer_total.present? && buyer_total != total }
  validate :buyer_total_covers_payments, if: :buyer_total_changed?
  validates :lines, presence: true, on: :create

  before_create :assign_number

  scope :active, -> { where(voided_at: nil) }
  scope :voided, -> { where.not(voided_at: nil) }
  scope :unpaid, -> { active.where(payment_status: UNPAID_STATUSES) }
  scope :newest_first, -> { order(number: :desc) }
  scope :in_season, ->(season) { where(sold_on: season.starts_on..season.ends_on) }

  def self.with_payment_status(status)
    case status
    when "unpaid" then unpaid
    when "voided" then voided
    when *PAYMENT_STATUSES then active.where(payment_status: status)
    else all
    end
  end

  # The amount of a net weight at a price: by the pound, or by the quintal
  # of `quintal_pounds`.
  def self.amount_for(net_weight, unit_price:, price_unit:, quintal_pounds: QUINTAL_POUNDS)
    pounds = BigDecimal(net_weight.to_s)
    price = BigDecimal(unit_price.to_s)
    (price_unit == "quintal" ? pounds / BigDecimal(quintal_pounds.to_s) * price : pounds * price).round(2)
  end

  def display_number = format("%04d", number)
  def audit_label = "#{display_number} · #{buyer&.name}"

  def voided? = voided_at.present?
  def paid? = payment_status == "paid"
  def partial? = payment_status == "partial"
  def pending? = payment_status == "pending"

  # Quintals of the sale, of its own pounds.
  def quintals = (net_weight / quintal_pounds).round(2)

  # The price of one pound: what a sum of money is worth in coffee.
  def price_per_pound = price_unit == "quintal" ? unit_price / quintal_pounds : unit_price

  # The buyer's gross weight of its shipments (destination scale): from the
  # lines already loaded with their shipments, or in one query.
  def gross_weight
    return lines.sum { |line| line.weighed_gross.to_d } if lines.loaded? && lines.all? { it.association(:shipment).loaded? && it.association(:shipment_part).loaded? }

    lines.joins(:shipment).left_joins(:shipment_part).sum("COALESCE(shipment_parts.destination_gross_weight, shipments.destination_gross_weight)")
  end

  # The coffee a sum of money stands for at the sale's price: net pounds,
  # and gross pounds in the sale's own gross-to-net proportion.
  def pounds_for(amount)
    net = price_per_pound.positive? ? (amount.to_d / price_per_pound).round(2) : 0
    gross = net_weight.positive? ? (net * gross_weight / net_weight).round(2) : 0
    { net:, gross: }
  end
  # The buyer's net − the local net, over its shipments.
  # Without the local scale of a shipment there is no difference (Fernando, 2026-11-12).
  def origin_missing? = origin_net_weight.nil?
  def net_difference = origin_net_weight && net_weight - origin_net_weight
  def difference_percent = origin_net_weight&.positive? ? (net_difference * 100 / origin_net_weight).round(2) : nil
  # That difference in money, at the sale's price per pound (Fernando,
  # 2026-10-25): below zero, coffee that left and was not charged for.
  def difference_amount = net_difference && (net_difference * price_per_pound).round(2)

  # Its local net once every shipment has the local scale (one was completed).
  def refresh_origin!
    current = lines.active.to_a
    update!(origin_net_weight: (current.sum(&:origin_net_weight) if current.all?(&:origin_net_weight)))
  end

  def over_tolerance?(tolerance = WeightTolerance.percent)
    tolerance.present? && difference_percent.present? && difference_percent.abs > tolerance
  end

  # What is collected: the buyer's settlement when entered, else the total.
  def amount_due = buyer_total || total
  # The buyer's settlement − the sale's total (below zero: it pays less).
  def settlement_difference = buyer_total && (buyer_total - total)

  def paid_total = payments.reject(&:new_record?).sum(&:amount)
  def balance_due = voided? ? 0 : [ amount_due - paid_total, 0 ].max
  # Collected over what is due now (its total was lowered by an edit).
  def overpaid_amount = voided? ? 0 : [ paid_total - amount_due, 0 ].max
  def overpaid? = overpaid_amount.positive?

  def human_payment_status = self.class.human_attribute_name("payment_status/#{payment_status}")
  # "Por quintal de 120 lb" or "Por libra".
  def human_price_unit
    return self.class.human_attribute_name("price_unit/pound") unless price_unit == "quintal"

    I18n.t("sales.sales.price_unit_quintal", pounds: quintal_pounds_label)
  end

  # Its pounds per quintal as they read: "120", "112.5".
  def quintal_pounds_label = ActiveSupport::NumberHelper.number_to_rounded(quintal_pounds, precision: 2, strip_insignificant_zeros: true)

  # "Equivale a … lb netas y … lb brutas", for a collection «con anticipo».
  def advance_pounds_text(amount)
    pounds = pounds_for(amount)
    I18n.t("sales.sales.advance_pounds", net: ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", pounds[:net])),
                                         gross: ActiveSupport::NumberHelper.number_to_delimited(format("%.2f", pounds[:gross])))
  end
  def human_coffee_state = Purchase.human_attribute_name("coffee_state/#{coffee_state}")

  # "Varias formas" when its payments used more than one.
  def human_payment_method
    return SalePayment.human_method(payment_method) if payment_method

    I18n.t("trading.invoices.mixed_payment_methods") if payments.many?
  end

  # Where it stands: voided, or its payment status.
  def state = voided? ? "voided" : payment_status

  def voidable? = !voided? && payments.none?

  # Status, date and method from the payments (read from the database).
  def refresh_payment_status!
    paid = payments.sum(:amount)
    status = if paid >= amount_due then "paid"
    elsif paid.positive? then "partial"
    else "pending"
    end
    methods = payments.unscope(:order).distinct.pluck(:payment_method)
    update!(payment_status: status, payment_method: (methods.first if methods.one?),
            paid_on: (status == "paid" ? (payments.maximum(:paid_on) || sold_on) : nil))
  end

  # Voids it and frees its shipments for another sale. Only without
  # payments, for everyone (Fernando, 2026-11-18).
  def void!(user, reason: nil)
    transaction do
      lock!
      if voided? || payments.any?
        errors.add(:base, voided? ? :already_voided : :has_payments)
        raise ActiveRecord::RecordInvalid, self
      end

      lines.includes(:shipment, :shipment_part).each { |line| line.update!(active: false) }
      update!(voided_at: Time.current, voided_by: user, void_reason: reason)
      # A part's pounds are to sell again (Fernando, 2026-12-19).
      parts = lines.filter_map(&:shipment_part)
      parts.each { it.void!(user) }
      Shipment.where(id: parts.map(&:shipment_id).uniq).find_each(&:reopen_parts!)
    end
  end

  # The local net of each line again, for a shipment sold in parts whose
  # parts changed (Shipment#refresh_shares!). Its amounts do not change.
  def refresh_local_shares!
    transaction do
      current = lines.active.includes(:shipment, :shipment_part).to_a
      current.each { |line| line.update!(origin_net_weight: line.local_net) }
      update!(origin_net_weight: (current.sum(&:origin_net_weight) if current.all?(&:origin_net_weight)))
    end
  end

  # Its shipments' weights, lines and total again, with its same shipments,
  # price and dates: after a local scale left empty was completed, or from
  # a data-maintenance task (sales:recalculate). All of it or nothing.
  def recalculate_weights!
    transaction do
      lock!
      price = { unit_price:, price_unit:, quintal_pounds: }
      valid_price = unit_price.to_d.positive? && price_unit.in?(PRICE_UNITS) && quintal_pounds.to_d.positive?
      current = lines.active.includes(:shipment, :shipment_part).to_a
      current.each do |line|
        line.update!(net_weight: line.weighed_net, origin_net_weight: line.local_net,
                     amount: valid_price ? self.class.amount_for(line.weighed_net, **price) : 0)
      end
      self.net_weight = current.sum(&:net_weight)
      self.origin_net_weight = (current.sum(&:origin_net_weight) if current.all?(&:origin_net_weight))
      self.total = valid_price ? self.class.amount_for(net_weight, **price) : 0
      save!
      lines.reset
      refresh_payment_status!
    end
  end

  # The main user's edit (Fernando, 2026-11-30): its fields and its
  # shipments (the ones taken out are free for another sale; the ones added
  # are the buyer's, weighed and unsold, all of one coffee state), then its
  # lines, total and payment status again. All of it or nothing.
  def revise!(attributes, shipment_ids:)
    ids = Array(shipment_ids).compact_blank.map(&:to_i).uniq
    transaction do
      lock!
      current = lines.active.includes(:shipment, :shipment_part).to_a
      # A part's line stays: its part is sold with this sale (Fernando, 2026-12-19).
      kept, dropped = current.partition { it.shipment_part_id || ids.include?(it.shipment_id) }
      new_ids = ids - kept.reject(&:shipment_part_id).map(&:shipment_id)
      added = buyer.shipments.owned.unsold.where(id: new_ids).lock.to_a
      states = (kept.map { it.shipment.coffee_state } + added.map(&:coffee_state)).uniq

      if ids.empty? && kept.none?(&:shipment_part_id) then errors.add(:lines, :blank)
      elsif added.size != new_ids.size then errors.add(:lines, :unavailable)
      elsif states.many? then errors.add(:lines, :mixed_states)
      end
      raise ActiveRecord::RecordInvalid, self if errors.any?

      dropped.each { it.update!(active: false) }
      added.each { lines.create!(shipment: it, net_weight: it.destination_net_weight, origin_net_weight: it.local_share(it.destination_net_weight), amount: 0) }
      lines.reset
      assign_attributes(attributes.to_h.symbolize_keys.slice(:sold_on, :price_unit, :unit_price, :quintal_pounds, :buyer_document_number, :observations))
      self.coffee_state = states.first
      @revising = true
      save!
      recalculate_weights!
    end
  ensure
    @revising = false
  end

  # Enters (or clears, with nil) the buyer's settlement and refreshes the status.
  def settle!(buyer_total:, reason:)
    transaction do
      lock!
      update!(buyer_total:, buyer_total_reason: reason)
      refresh_payment_status!
    end
  end

  private
    # Sold after the buyer weighed each of its shipments (Fernando, 2026-11-18).
    def sold_after_arrival
      return unless sold_on

      current = new_record? ? lines.to_a : lines.active.includes(:shipment, :shipment_part).to_a
      current.select { it.shipment && it.received_on && it.received_on > sold_on }.sort_by { it.shipment.number }.each do |line|
        errors.add(:sold_on, :before_arrival, number: line.shipment.display_number, date: I18n.l(line.received_on))
      end
    end

    def buyer_total_covers_payments
      return unless buyer_total

      paid = payments.sum(:amount)
      errors.add(:buyer_total, :below_paid, paid: ActiveSupport::NumberHelper.number_to_currency(paid)) if buyer_total < paid
    end

    def assign_number
      self.class.connection.execute("SELECT pg_advisory_xact_lock(#{NUMBERING_LOCK_KEY})")
      self.number = (self.class.maximum(:number) || 0) + 1
    end
end
