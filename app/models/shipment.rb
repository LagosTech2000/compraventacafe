# A vehicle that leaves with coffee for a buyer ("salida de camión",
# Fernando, 2026-10-23). It is weighed on the local scale before leaving
# (origin) and again on the buyer's scale (destination). Each net weight
# uses the purchase calculation (PurchaseCalculation) with the sacks
# counted: (gross − 1 lb × sacks) × (1 − humidity%) × (1 − damage%), or
# × yield for cherry.
#
# The stock goes down by the origin net (CoffeeStock). The difference
# between both scales is shown, and stands out when it passes the
# tolerance of the site settings. A sale (Sale) charges the destination net.
#
# Administrators may leave the local scale out (Fernando, 2026-11-12). Since
# 2026-11-29 its weight is then its lots' (#origin_from_lots: gross and net
# of the lots it carries, the sacks typed; no shrink); it needs lots or
# invoices. Before, it stayed empty (#origin_missing?) until completed.
#
# Stages: in transit → received (weighed at destination) → sold; or voided.
# Weights are kept as calculated: they change only when an input does.
# A shipment in a sale is not changed nor voided; voided, its coffee is
# back in stock.
class Shipment < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include DayLock
  live_updates :sales

  NUMBERING_LOCK_KEY = 7_301_002
  # selling: sold in parts, with coffee still to sell (Fernando, 2026-12-19).
  STATUSES = %w[in_transit received selling sold voided].freeze
  SIDES = %w[origin destination].freeze
  MAX_WEIGHT = 1_000_000
  MAX_SACKS = 10_000
  # What each side's calculation reads.
  INPUTS = %w[gross_weight sacks humidity_percent damage_percent yield_factor].freeze
  ORIGIN_COLUMNS = (INPUTS + %w[tare net_weight]).map { "origin_#{it}" }.freeze
  DESTINATION_COLUMNS = (INPUTS + %w[tare net_weight]).map { "destination_#{it}" }.freeze
  # A closed day (DayLock): what left that day no longer changes; the buyer's
  # scale of one that left before still comes in on an open day.
  PARTS_COLUMNS = %w[sold_in_parts parts_finished_at].freeze
  locks_day :departed_at, free: DESTINATION_COLUMNS + PARTS_COLUMNS + %w[received_on weight_note_number shrink_reason difference_reason observations]
  locks_day :received_on, free: PARTS_COLUMNS + %w[shrink_reason difference_reason observations]
  # The local scale: the gross weight and sacks typed, or the sums of
  # weighings (ShipmentWeighing), as in the purchases.
  WEIGHT_MODES = Purchase::WEIGHT_MODES

  belongs_to :buyer
  # The warehouse it leaves from (client, 2026-10-26).
  belongs_to :warehouse
  # Who hauled it and in what vehicle (catalogs apart), and who drove it: an
  # employee of the Planilla interna, or a name typed (Fernando, 2026-10-25).
  # A carrier or a driver, one or the other (client, 2026-10-30); with a
  # carrier, optionally what it is paid for the trip (#trip_price).
  belongs_to :carrier, optional: true
  # The trip price goes out of an account (client, 2026-12-21: «caja
  # principal», the one suggested for cash, changeable) with its payment
  # method, on the day it leaves (#trip_paid_on). The ones from before
  # keep no account: no money moved.
  belongs_to :trip_money_account, class_name: "MoneyAccount", optional: true
  belongs_to :vehicle, optional: true
  belongs_to :driver, class_name: "StaffMember", optional: true
  belongs_to :created_by, class_name: "User"
  belongs_to :voided_by, class_name: "User", optional: true
  has_many :sale_lines, dependent: :restrict_with_error
  # The line of its own buyer's scale (a part's line is the part's).
  has_one :active_sale_line, -> { where(active: true, shipment_part_id: nil) }, class_name: "SaleLine", inverse_of: :shipment
  # Sold in parts (Fernando, 2026-12-19): the other buyers' parts, and what
  # came back to a warehouse.
  has_many :parts, -> { order(:id) }, class_name: "ShipmentPart", dependent: :restrict_with_error, inverse_of: :shipment
  has_one :shipment_return, dependent: :restrict_with_error, inverse_of: :shipment
  has_one :sale, through: :active_sale_line
  has_many :weighings, -> { order(:id) }, class_name: "ShipmentWeighing", dependent: :destroy, inverse_of: :shipment
  # Its lots of purchased coffee (Fernando, 2026-11-13; before, its purchase
  # invoices): what it takes from the stock, its cost and its shrink.
  has_many :coffee_batches, -> { order(:number) }, dependent: :restrict_with_error, inverse_of: :shipment
  # Its cost (Fernando, 2026-11-12, ShipmentCostSummary): its lots, the costs
  # registered from it and the expenses of Control financiero assigned to it.
  has_many :costs, -> { chronological }, class_name: "ShipmentCost", dependent: :restrict_with_error, inverse_of: :shipment
  has_many :expenses, dependent: :restrict_with_error
  accepts_nested_attributes_for :weighings, allow_destroy: true, reject_if: :blank_weighing?

  normalizes :weight_note_number, :driver_name, with: ->(value) { value.squish.presence }
  normalizes :observations, with: FieldFormats::STRIP

  validates :departed_at, presence: true
  validates :departed_at, :received_on, not_in_future: true
  validates :coffee_state, inclusion: { in: Purchase::COFFEE_STATES }
  validates :origin_weight_mode, inclusion: { in: WEIGHT_MODES }
  validate :weighings_present, if: :by_weighings?
  validates :weight_note_number, length: { maximum: 60 }
  validate :weight_note_once_per_buyer, if: -> { weight_note_number.present? && (will_save_change_to_weight_note_number? || will_save_change_to_buyer_id?) }
  validate :received_before_its_sale, if: -> { persisted? && received_on && will_save_change_to_received_on? }
  validates :driver_name, length: { maximum: 120 }
  # Only who drives (StaffMember.drivers, Fernando 2026-11-23); one already on it stays.
  validate { errors.add(:driver, :not_a_driver) if will_save_change_to_driver_id? && driver && !driver.driver? }
  validates :trip_price, numericality: { greater_than: 0, less_than: 100_000_000 }, allow_nil: true
  with_options if: :trip_payment_changed? do
    validates :trip_money_account, presence: true
    validates :trip_payment_method, inclusion: { in: Invoice::PAYMENT_METHODS }
    validate { errors.add(:trip_money_account, :inactive) if trip_money_account && !trip_money_account.active? }
  end
  validate :keeps_its_batches, if: -> { persisted? && (will_save_change_to_coffee_state? || will_save_change_to_warehouse_id?) }
  validate :batches_fit, if: -> { @batch_ids }
  validate :coffee_in_before_departure, if: -> { @batch_ids || (persisted? && will_save_change_to_departed_at?) }
  validate :carrier_or_driver, if: -> { will_save_change_to_carrier_id? || will_save_change_to_driver_id? || will_save_change_to_driver_name? }
  validate :carrier_and_vehicle_active
  validate :warehouse_active, if: :will_save_change_to_warehouse_id?
  validates :observations, length: { maximum: 500 }
  validates :shrink_reason, :difference_reason, length: { maximum: 500 }
  # A difference over its tolerance asks for a reason in the forms that
  # enter it (Fernando, 2026-11-18): never blocks otherwise; the detail
  # says what is missing (#missing_reasons).
  validate :reasons_given, if: :asking_reasons
  validate :lots_for_the_weight, if: :skipping_origin?
  with_options unless: -> { origin_left_empty? || origin_from_lots? } do
    validates :origin_gross_weight, numericality: { greater_than: 0, less_than: MAX_WEIGHT }
    validates :origin_sacks, numericality: { only_integer: true, greater_than: 0, less_than: MAX_SACKS }
    validate :inputs_of_origin
  end
  validate :destination_complete, if: -> { receiving || destination_entered? }
  validate :received_after_departure
  validate :buyer_active, if: :will_save_change_to_buyer_id?
  validate :closed_once_weighed, on: :update
  validate :keeps_its_parts, if: -> { persisted? && will_save_change_to_sold_in_parts? && !sold_in_parts? }
  # After the first count, never more than there is (Fernando, 2026-11-18).
  validate :within_stock, if: :takes_other_coffee?

  # First: by weighings, the local gross weight and sacks come from them.
  before_validation { self.warehouse ||= Warehouse.main! if new_record? }
  before_validation :scale_back, if: :scale_given?
  before_validation :clear_origin, if: :skipping_origin?
  before_validation :origin_from_its_lots, if: -> { skipping_origin? || (origin_from_lots? && @batch_ids) }
  before_validation :sum_weighings, unless: -> { origin_left_empty? || origin_from_lots? }
  before_validation :clear_unused_inputs
  before_validation -> { calculate("origin") }, if: -> { !origin_left_empty? && !origin_from_lots? && recalculate?("origin") }
  before_validation -> { calculate("destination") }, if: -> { recalculate?("destination") }
  before_validation :assign_season
  # The employee chosen as driver wins over a name typed.
  before_validation { self.driver_name = nil if driver_id }
  # Only when the form chose (an arrival or a void leaves the old ones as they are).
  before_validation :keep_one_transport, if: -> { @transport_mode.present? }
  before_validation :date_the_trip_payment
  before_create :assign_number

  # Set when the destination weighing is saved: then it is required.
  attr_accessor :receiving
  # Set by the forms that enter its weights or lots: then a difference over
  # its tolerance needs its reason.
  attr_accessor :asking_reasons
  # The form's «Sin báscula local», and whether whoever saves may use it
  # (administrators, set by the controller).
  attr_accessor :skip_origin, :origin_skippable

  # A local scale left empty, completed after it was sold: its sale's local
  # net follows.
  after_update :refresh_sale_weights, if: -> { (sold? || sold_in_parts?) && (saved_change_to_origin_net_weight? || saved_change_to_destination_net_weight?) }
  # The lots the form chose (Nueva salida, Fernando, 2026-11-13).
  after_save :take_batches, if: -> { @batch_ids }

  # What left the stock (Fernando, 2026-11-13), in SQL: its lots' pounds
  # (that share of each purchase), or without lots its local net (nothing
  # without the local scale).
  def self.batches_sql(column) = "(SELECT SUM(#{CoffeeBatch.share_sql(column, batches: "batches")}) FROM coffee_batches batches WHERE batches.shipment_id = shipments.id)"
  STOCK_NET_SQL = "COALESCE(#{batches_sql(:net_weight)}, shipments.origin_net_weight)".freeze
  STOCK_GROSS_SQL = "COALESCE(#{batches_sql(:gross_weight)}, shipments.origin_gross_weight)".freeze
  # Shrink (merma, Fernando, 2026-11-13): what its lots' purchases say − what
  # its local scale gave. Positive: weight was lost. Only with lots and the local scale.
  SHRINK_GROSS_SQL = "(#{batches_sql(:gross_weight)} - shipments.origin_gross_weight)".freeze
  SHRINK_NET_SQL = "(#{batches_sql(:net_weight)} - shipments.origin_net_weight)".freeze
  # What its buyers weighed (Fernando, 2026-12-19): its own buyer's scale
  # and its parts'. What is compared with the local scale: that and what
  # came back, once nothing is left to sell (nil until then).
  WEIGHED_NET_SQL = <<~SQL.squish.freeze
    (shipments.destination_net_weight + COALESCE((SELECT SUM(parts.destination_net_weight) FROM shipment_parts parts
      WHERE parts.shipment_id = shipments.id AND parts.voided_at IS NULL), 0))
  SQL
  COMPARED_NET_SQL = <<~SQL.squish.freeze
    (CASE WHEN shipments.sold_in_parts AND shipments.parts_finished_at IS NULL THEN NULL
      ELSE #{WEIGHED_NET_SQL} + COALESCE((SELECT back.net_weight FROM shipment_returns back WHERE back.shipment_id = shipments.id), 0) END)
  SQL

  TRANSPORT_MODES = %w[carrier driver].freeze
  # What the form chose: a carrier or a driver. The other one is cleared.
  attr_writer :transport_mode

  def transport_mode
    @transport_mode.presence_in(TRANSPORT_MODES) || (driver_id || driver_name.present? ? "driver" : "carrier")
  end

  # The number the next shipment takes (shown in «Nueva salida»; the real
  # one is given when saving, so two at once still get their own).
  def self.next_number = (maximum(:number) || 0) + 1

  scope :active, -> { where(voided_at: nil) }
  scope :voided, -> { where.not(voided_at: nil) }
  scope :in_transit, -> { active.where(received_on: nil) }
  scope :received, -> { active.where.not(received_on: nil) }
  scope :sold, -> { active.where(id: SaleLine.active.own.select(:shipment_id)) }
  # Weighed at destination and waiting for a sale.
  scope :unsold, -> { received.where.not(id: SaleLine.active.own.select(:shipment_id)) }
  # Sold in parts with coffee still to sell, or a part to sell again.
  scope :selling, -> { received.where(sold_in_parts: true, parts_finished_at: nil) }
  scope :not_selling, -> { where.not(sold_in_parts: true).or(where.not(parts_finished_at: nil)) }
  scope :on, ->(dates) { where(departed_at: Purchase.day_range(dates)) }
  scope :received_on_day, ->(date) { where(received_on: date) }
  scope :newest_first, -> { order(departed_at: :desc, id: :desc) }

  def self.with_status(status)
    case status
    when "in_transit" then in_transit
    when "received" then unsold.not_selling
    when "selling" then selling
    when "sold" then sold.not_selling
    when "voided" then voided
    else all
    end
  end

  def display_number = format("%04d", number)

  # Who drove it: the employee chosen, or the name typed.
  def driver_label = driver&.full_name || driver_name

  def audit_label = "#{display_number} · #{buyer&.name}"

  def voided? = voided_at.present?
  def received? = received_on.present?
  def sold? = active_sale_line.present?
  def cherry? = coffee_state == "cherry"
  def by_weighings? = origin_weight_mode == "weighings"

  # Weighings that stay after saving (the form may mark some for removal).
  def kept_weighings = weighings.reject(&:marked_for_destruction?)

  def status
    if voided? then "voided"
    elsif received? && selling? then "selling"
    elsif sold? then "sold"
    elsif received? then "received"
    else "in_transit"
    end
  end

  def human_status = self.class.human_attribute_name("status/#{status}")
  def human_coffee_state = Purchase.human_attribute_name("coffee_state/#{coffee_state}")

  def season = Season.new(season_year)

  # Registered without the local scale, not completed yet.
  def origin_missing? = origin_net_weight.nil?

  # QQ of 125 lb, as the purchases count them.
  def origin_quintals = origin_net_weight && PurchaseCalculation.quintals(origin_net_weight)
  def destination_quintals = destination_net_weight && PurchaseCalculation.quintals(destination_net_weight)

  # Destination net − origin net: negative when the buyer's scale gave less.
  # Sold in parts: every buyer's scale and what came back, once nothing is
  # left to sell.
  def net_difference
    return unless destination_net_weight && origin_net_weight
    return destination_net_weight - origin_net_weight unless sold_in_parts?

    weighed_net + returned_net - origin_net_weight unless selling?
  end

  # Sold in parts with coffee still to sell (or a part to sell again).
  def selling? = sold_in_parts? && parts_finished_at.nil? && !voided?
  # Saved ones only: a part being written is not sold yet.
  def active_parts = parts.select { it.persisted? && !it.voided? }
  # What its buyers weighed: its own buyer's scale and every part's.
  def weighed_net = destination_net_weight.to_d + active_parts.sum(0.to_d, &:destination_net_weight)
  def returned_net = shipment_return&.net_weight.to_d || 0.to_d
  # What the truck carried: its local scale (or its lots' pounds).
  def carried_net = origin_net_weight || stock_net_weight
  # How many parts it was sold in: its own buyer's and the others.
  def part_count = 1 + active_parts.size

  # Pounds still to sell: what it carried − what its buyers weighed − what
  # came back. Never below zero (the buyers' scales may give more).
  def left_to_sell
    return 0.to_d unless selling? && carried_net

    [ carried_net.to_d - weighed_net - returned_net, 0 ].max
  end

  # The local net that goes with a buyer's net, for the sale's difference:
  # its local scale when sold whole; sold in parts, its share of the local
  # scale (less what came back) in proportion to its buyer's net, once
  # nothing is left; until then its own net (no difference yet).
  def local_share(net)
    return origin_net_weight unless sold_in_parts?
    return net if selling?
    return nil unless origin_net_weight

    total = weighed_net
    total.positive? ? ((origin_net_weight - returned_net) * net.to_d / total).round(2) : net
  end

  # The one weighing of a buyer with that note (normalized), but this one:
  # a shipment or a part's shipment.
  # A weight note without spaces, capitals or leading zeros, of a table.
  SHIPMENT_NOTE_SQL = "LTRIM(UPPER(REGEXP_REPLACE(shipments.weight_note_number, '\\s', '', 'g')), '0') = ?".freeze
  PART_NOTE_SQL = "LTRIM(UPPER(REGEXP_REPLACE(shipment_parts.weight_note_number, '\\s', '', 'g')), '0') = ?".freeze

  def self.weight_note_taken(buyer_id, note, except_shipment: nil, except_part: nil)
    shipments = active.where(buyer_id:).where(SHIPMENT_NOTE_SQL, note)
    shipments = shipments.where.not(id: except_shipment.id) if except_shipment&.id
    parts = ShipmentPart.active.where(buyer_id:).where(PART_NOTE_SQL, note)
    parts = parts.where.not(id: except_part.id) if except_part&.id
    shipments.order(:number).first || active.where(id: parts.select(:shipment_id)).order(:number).first
  end

  # Nothing left to sell (Fernando, 2026-12-19: «Ya no queda más»): its
  # sales' local share follows.
  def finish_parts!
    transaction do
      update!(sold_in_parts: true, parts_finished_at: Time.current)
      refresh_shares!
    end
  end

  # Coffee to sell again: a part's sale was voided or what came back was removed.
  def reopen_parts!
    transaction do
      update!(parts_finished_at: nil)
      refresh_shares!
    end
  end

  # Each sale of its parts with its local share again.
  def refresh_shares!
    parts.reset
    association(:shipment_return).reset
    Sale.where(id: SaleLine.active.where(shipment_id: id).select(:sale_id)).find_each(&:refresh_local_shares!)
  end

  def difference_percent
    return unless net_difference && origin_net_weight.positive?

    (net_difference * 100 / origin_net_weight).round(2)
  end

  # Over the tolerance either way (more or less). No tolerance set: never.
  def over_tolerance?(tolerance = WeightTolerance.percent)
    tolerance.present? && difference_percent.present? && difference_percent.abs > tolerance
  end

  # Its shrink over the purchases ↔ local scale tolerance (either way).
  def shrink_over_tolerance?(tolerance = WeightTolerance.shrink_percent)
    tolerance.present? && shrink_percent.present? && shrink_percent.abs > tolerance
  end

  # The differences over their tolerance without a reason: :shrink, :difference.
  def missing_reasons
    return [] if voided?

    [ (:shrink if shrink_over_tolerance? && shrink_reason.blank?), (:difference if over_tolerance? && difference_reason.blank?) ].compact
  end

  # What left the stock of some shipments, in one query: { id => [net, gross] }.
  def self.stock_weights(ids)
    return {} if ids.empty?

    where(id: ids).pluck(:id, Arel.sql(STOCK_NET_SQL), Arel.sql(STOCK_GROSS_SQL)).to_h { |id, net, gross| [ id, [ net&.to_d&.round(2), gross&.to_d&.round(2) ] ] }
  end

  # Shrink of some shipments, in one query: { id => [gross, net] } (nil without lots or local scale).
  def self.shrinks(ids)
    return {} if ids.empty?

    where(id: ids).pluck(:id, Arel.sql(SHRINK_GROSS_SQL), Arel.sql(SHRINK_NET_SQL)).to_h { |id, gross, net| [ id, [ gross&.to_d&.round(2), net&.to_d&.round(2) ] ] }
  end

  # The lots chosen in the form: ids of free lots (or already its own).
  def batch_ids = @batch_ids || coffee_batch_ids

  def batch_ids=(ids)
    @batch_ids = Array(ids).compact_blank.map(&:to_i).uniq
  end

  # Its lots' pounds and value together (nil without lots).
  def batch_totals
    return @batch_totals if defined?(@batch_totals)

    ids = coffee_batches.map(&:id)
    @batch_totals = ids.any? ? CoffeeBatch::Totals.by_batch(ids).values.reduce(CoffeeBatch::Totals.zero, :+) : nil
  end

  def batches? = batch_totals.present?

  def reload(*)
    remove_instance_variable(:@batch_totals) if defined?(@batch_totals)
    super
  end

  # What left the stock: its lots' pounds, or its local scale without lots.
  def stock_net_weight = batches? ? batch_totals.net : origin_net_weight
  def stock_gross_weight = batches? ? batch_totals.gross : origin_gross_weight

  # Shrink (merma): its lots' purchases − its local scale; positive, weight
  # was lost. Nil without lots or without the local scale.
  def shrink_gross = (batch_totals.gross - origin_gross_weight.to_d if batches? && origin_gross_weight)
  def shrink_net = (batch_totals.net - origin_net_weight.to_d if batches? && origin_net_weight)

  def shrink_percent
    return unless shrink_net && batch_totals.net.positive?

    (shrink_net * 100 / batch_totals.net).round(2)
  end

  # Takes its coffee out of the shipments and back to stock. Only while it
  # is in no sale.
  # Voided, its lots and assigned expenses are free for another shipment.
  def void!(user)
    transaction do
      coffee_batches.each { it.update!(shipment: nil) }
      expenses.each { it.update!(shipment: nil) }
      update!(voided_at: Time.current, voided_by: user)
    end
  end

  # Not with costs registered from it: remove them first (as a process).
  def voidable? = !voided? && !sold? && costs.none? && active_parts.none? && shipment_return.nil?

  # Removes the buyer's scale (Fernando, 2026-11-15): back to «en camino».
  # Not while in a sale, which charges that weight.
  def remove_destination!
    raise ActiveRecord::RecordInvalid, self if sold? && errors.add(:base, :sold_destination)
    raise ActiveRecord::RecordInvalid, self if (active_parts.any? || shipment_return) && errors.add(:base, :parts_destination)

    DESTINATION_COLUMNS.each { self[it] = nil }
    self.received_on = nil
    self.weight_note_number = nil
    @removing_destination = true
    save!
  ensure
    @removing_destination = false
  end

  def destination_entered?
    received_on.present? || INPUTS.any? { |input| public_send("destination_#{input}").present? }
  end

  private
    def blank_weighing?(attributes)
      attributes["id"].blank? && attributes.values_at("gross_weight", "sacks").all?(&:blank?)
    end

    # By weighings, the local gross weight and sacks are their sums (never
    # typed). Back to one figure, the old weighings are removed.
    def sum_weighings
      if by_weighings?
        kept = kept_weighings
        self.origin_gross_weight = kept.sum { |weighing| weighing.gross_weight.to_d }
        self.origin_sacks = kept.sum { |weighing| weighing.sacks.to_i }
      elsif will_save_change_to_origin_weight_mode?
        weighings.each(&:mark_for_destruction)
      end
    end

    def weighings_present
      errors.add(:weighings, :blank) if kept_weighings.empty?
    end

    def recalculate?(side)
      return false if side == "destination" && !destination_entered?

      new_record? || INPUTS.any? { |input| will_save_change_to_attribute?("#{side}_#{input}") } || will_save_change_to_coffee_state?
    end

    # Cherry uses the yield; parchment, humidity and damage (empty damage
    # is 0 %, as in the purchases).
    def clear_unused_inputs
      SIDES.each do |side|
        next if side == "destination" && !destination_entered?
        next if side == "origin" && (origin_left_empty? || origin_from_lots?)

        if cherry?
          self["#{side}_humidity_percent"] = self["#{side}_damage_percent"] = nil
        else
          self["#{side}_damage_percent"] ||= 0
          self["#{side}_yield_factor"] = nil
        end
      end
    end

    def calculate(side)
      gross = self["#{side}_gross_weight"]
      sacks = self["#{side}_sacks"]
      inputs = cherry? ? [ self["#{side}_yield_factor"] ] : [ self["#{side}_humidity_percent"], self["#{side}_damage_percent"] ]
      return unless gross.present? && sacks.present? && inputs.all?(&:present?)

      calculation = PurchaseCalculation.new(coffee_state:, gross_weight: gross, price_per_pound: 0,
                                            humidity_percent: self["#{side}_humidity_percent"],
                                            damage_percent: self["#{side}_damage_percent"],
                                            yield_factor: self["#{side}_yield_factor"], counted_sacks: sacks,
                                            tare_per_sack: side == "destination" ? PurchaseCalculation::BUYER_TARE_PER_SACK : PurchaseCalculation::TARE_PER_SACK)
      self["#{side}_tare"] = calculation.tare
      self["#{side}_net_weight"] = calculation.net_weight
    end

    def inputs_of_origin
      side_inputs("origin")
    end

    def destination_complete
      errors.add(:received_on, :blank) if received_on.blank?
      errors.add(:destination_gross_weight, :blank) if destination_gross_weight.blank?
      errors.add(:destination_sacks, :blank) if destination_sacks.blank?
      if destination_gross_weight.present? && !(destination_gross_weight.positive? && destination_gross_weight < MAX_WEIGHT)
        errors.add(:destination_gross_weight, :invalid)
      end
      if destination_sacks.present? && !(destination_sacks.positive? && destination_sacks < MAX_SACKS)
        errors.add(:destination_sacks, :invalid)
      end
      side_inputs("destination")
    end

    def side_inputs(side)
      if cherry?
        value = self["#{side}_yield_factor"]
        errors.add(:"#{side}_yield_factor", :invalid) unless value.present? && value.positive? && value <= 1
      else
        %w[humidity_percent damage_percent].each do |input|
          value = self["#{side}_#{input}"]
          errors.add(:"#{side}_#{input}", :invalid) unless value.present? && value >= 0 && value < 100
        end
      end
    end

    def received_after_departure
      return unless received_on && departed_at

      errors.add(:received_on, :before_departure) if received_on < departed_at.in_time_zone.to_date
    end

    def buyer_active
      errors.add(:buyer, :inactive) if buyer && !buyer.active?
    end

    def carrier_and_vehicle_active
      errors.add(:carrier, :inactive) if will_save_change_to_carrier_id? && carrier && !carrier.active?
      errors.add(:vehicle, :inactive) if will_save_change_to_vehicle_id? && vehicle && !vehicle.active?
    end

    # Weighed at destination or sold, it is closed for everyone (Fernando,
    # 2026-11-18; from 2026-11-15 an administrator could change the scales
    # of a sold one). Only its observations, who carried it and, before the
    # sale, the trip price and voiding it change; a local scale left empty
    # can still be completed. To correct it: weighed and not sold, its
    # buyer's scale is removed (#remove_destination!); sold, the sale is
    # voided first.
    def closed_once_weighed
      return if @removing_destination || Current.unlocked?
      return unless sold? || received_on_in_database.present?

      free = %w[updated_at lock_version observations carrier_id vehicle_id driver_id driver_name shrink_reason difference_reason] + PARTS_COLUMNS
      free += %w[trip_price trip_money_account_id trip_payment_method trip_paid_on voided_at voided_by_id] unless sold?
      free += ORIGIN_COLUMNS + %w[origin_weight_mode] if origin_net_weight_in_database.nil?
      errors.add(:base, sold? ? :sold : :received, sale: sale&.display_number) if (changed - free).any?
    end

    # Not sold whole again while it has parts or what came back.
    def keeps_its_parts
      errors.add(:sold_in_parts, :has_parts) if active_parts.any? || shipment_return
    end

    def takes_other_coffee?
      return false if voided_at
      return true if new_record? || @batch_ids

      %w[origin_net_weight departed_at coffee_state warehouse_id].any? { will_save_change_to_attribute?(it) }
    end

    # What it takes: its lots' net (the ones the form chose, or its own), or
    # its local net without lots.
    def within_stock
      ids = @batch_ids || (persisted? ? coffee_batches.ids : [])
      net = ids.any? ? CoffeeBatch::Totals.by_batch(ids).values.sum(0.to_d, &:net) : origin_net_weight.to_d
      before = (Shipment.stock_weights([ id ])[id]&.first.then { [ departed_at_in_database, it ] } if persisted?)
      StockGuard.check(self, coffee_state:, warehouse:, at: departed_at, net:, before:)
    end

    # Its shrink as it is about to be saved: the lots the form chose (or
    # its own) against its local net.
    def pending_shrink_percent
      ids = @batch_ids || (persisted? ? coffee_batches.ids : [])
      return unless ids.any? && origin_net_weight

      net = CoffeeBatch::Totals.by_batch(ids).values.sum(0.to_d, &:net)
      ((net - origin_net_weight) * 100 / net).round(2) if net.positive?
    end

    def shrink_inputs_changed?
      new_record? || will_save_change_to_origin_net_weight? || (@batch_ids && @batch_ids.sort != coffee_batch_ids.sort)
    end

    def reasons_given
      percent = ->(value) { ActiveSupport::NumberHelper.number_to_percentage(value.abs, precision: 2, strip_insignificant_zeros: true, format: "%n %") }
      if shrink_reason.blank? && shrink_inputs_changed? && (tolerance = WeightTolerance.shrink_percent) &&
         (shrink = pending_shrink_percent) && shrink.abs > tolerance
        errors.add(:shrink_reason, :over_tolerance, percent: percent.(shrink), tolerance: percent.(tolerance))
      end
      return unless receiving && difference_reason.blank? && over_tolerance?

      errors.add(:difference_reason, :over_tolerance, percent: percent.(difference_percent), tolerance: percent.(WeightTolerance.percent))
    end

    def skipping_origin? = ActiveModel::Type::Boolean.new.cast(skip_origin) && origin_skippable.present?

    # An administrator unchecked «Sin báscula local» on one that took its
    # lots' weight: the local scale typed counts again.
    def scale_given? = origin_from_lots? && origin_skippable.present? && skip_origin.present? && !ActiveModel::Type::Boolean.new.cast(skip_origin)

    def scale_back
      self.origin_from_lots = false
      self.origin_net_weight = nil if origin_net_weight == origin_net_weight_in_database
    end

    # Its lots' gross and net pounds are the local scale's (Fernando,
    # 2026-11-29); the sacks stay as typed. No humidity, damage nor tare:
    # its net comes from its purchases.
    def origin_from_its_lots
      totals = CoffeeBatch::Totals.by_batch(batch_ids)
      self.origin_from_lots = true
      self.origin_weight_mode = "single"
      %w[humidity_percent damage_percent yield_factor tare].each { self["origin_#{it}"] = nil }
      self.origin_gross_weight = totals.values.sum(0.to_d, &:gross).round(2)
      self.origin_net_weight = totals.values.sum(0.to_d, &:net).round(2)
    end

    def lots_for_the_weight
      errors.add(:base, :skip_needs_lots) if batch_ids.blank?
      errors.add(:origin_sacks, :blank) if origin_sacks.blank?
      errors.add(:origin_sacks, :invalid) if origin_sacks.present? && !(origin_sacks.positive? && origin_sacks < MAX_SACKS)
    end

    # Empty and staying so: an administrator chose it, or it was saved empty
    # and nothing of the local scale comes now (an arrival, another edit).
    def origin_left_empty?
      return true if skipping_origin?
      return false if new_record? || !origin_net_weight_in_database.nil?

      origin_gross_weight.blank? && origin_sacks.blank? && kept_weighings.empty?
    end

    # Without the local scale: nothing of it is kept but the sacks typed.
    def clear_origin
      sacks = origin_sacks
      ORIGIN_COLUMNS.each { self[it] = nil }
      self.origin_sacks = sacks
      self.origin_weight_mode = "single"
      weighings.each(&:mark_for_destruction)
    end

    def refresh_sale_weights
      sale&.recalculate_weights!
      refresh_shares! if sold_in_parts?
    end

    def assign_season
      self.season_year = Season.for(departed_at.in_time_zone.to_date).year if departed_at
    end

    # A carrier or a driver, never both (client, 2026-10-30); the trip price
    # goes with the carrier.
    # A trip price typed or changed moves money (or an old one given an account).
    def trip_payment_changed?
      trip_price.present? && (new_record? || will_save_change_to_trip_price? || will_save_change_to_trip_money_account_id? ||
                              will_save_change_to_trip_payment_method?)
    end

    # Paid the day it leaves; without a price, nothing moved.
    def date_the_trip_payment
      if trip_price.blank?
        self.trip_money_account = nil
        self.trip_payment_method = nil
        self.trip_paid_on = nil
      elsif trip_money_account_id
        self.trip_paid_on = departed_at&.in_time_zone&.to_date
      end
    end

    def keep_one_transport
      if transport_mode == "driver"
        self.carrier = nil
      else
        self.driver = nil
        self.driver_name = nil
      end
      self.trip_price = nil unless carrier
    end

    def carrier_or_driver
      errors.add(:base, :carrier_and_driver) if carrier_id && (driver_id || driver_name.present?)
    end

    def assign_number
      self.class.connection.execute("SELECT pg_advisory_xact_lock(#{NUMBERING_LOCK_KEY})")
      self.number = (self.class.maximum(:number) || 0) + 1
    end

    def warehouse_active
      errors.add(:warehouse, :inactive) if warehouse && !warehouse.active?
    end

    # Its lots are of its coffee state and warehouse: they do not change with them.
    def keeps_its_batches
      return if @batch_ids&.empty?

      errors.add(:base, :has_batches) if coffee_batches.exists?
    end

    def batches_fit
      chosen = CoffeeBatch.where(id: @batch_ids).to_a
      errors.add(:base, :batches_gone) if chosen.size != @batch_ids.size
      chosen.each do |batch|
        if batch.shipment_id && batch.shipment_id != id
          errors.add(:base, :batch_taken, batch: batch.label)
        elsif batch.closed?
          errors.add(:base, :batch_closed, batch: batch.label)
        elsif batch.coffee_state != coffee_state || batch.warehouse_id != warehouse_id
          errors.add(:base, :batch_other_coffee, batch: batch.label)
        end
      end
    end

    # A buyer's weight note goes on one shipment only (Fernando, 2026-11-18:
    # the note 73 was on two at once). Compared without spaces, case or
    # leading zeros («073» is «73»).
    def weight_note_once_per_buyer
      note = weight_note_number.gsub(/\s/, "").upcase.sub(/\A0+/, "")
      other = self.class.weight_note_taken(buyer_id, note, except_shipment: self)
      errors.add(:weight_note_number, :taken_by, number: other.display_number) if other
    end

    # Weighed at the buyer's before the sale that charges it (Fernando, 2026-11-18).
    def received_before_its_sale
      sale = active_sale_line&.sale
      errors.add(:received_on, :after_sale, number: sale.display_number, date: I18n.l(sale.sold_on)) if sale && received_on > sale.sold_on
    end

    # Its lots carry only coffee that was in the warehouse when it left
    # (Fernando, 2026-11-18): a purchase or a process result after the
    # departure does not go on it.
    def coffee_in_before_departure
      return unless departed_at

      ids = @batch_ids || coffee_batches.ids
      CoffeeBatch.late_for(ids, departed_at.in_time_zone).each { |batch, entered| errors.add(:base, CoffeeBatch.late_message(batch, entered, self)) }
    end

    # The lots chosen join it; the ones left out are free again.
    def take_batches
      coffee_batches.where.not(id: @batch_ids).find_each { it.update!(shipment: nil) }
      CoffeeBatch.where(id: @batch_ids).where(shipment_id: nil).includes(:shipment).find_each { it.update!(shipment: self) }
      coffee_batches.reset
      remove_instance_variable(:@batch_totals) if defined?(@batch_totals)
      @batch_ids = nil
    end
end
