# Coffee converted from one state to the next (Fernando, 2026-10-25): cherry
# to wet parchment, wet to dry parchment, in two steps:
#
# 1. The gross pounds that go in are weighed: they leave their state at
#    once and are "in process" (CoffeeStock#in_process).
# 2. The coffee that came out in the new state is weighed (one result, it
#    is finished): it adds to that state.
#
# What goes in leaves the stock at the net/gross proportion of its state
# (.ratio_for): the one in stock that day; with no stock of that state, its
# purchases'; with none, the purchase form's defaults (cherry's yield,
# 1 − the parchment's humidity). What comes out is weighed like a purchase
# or a shipment (Fernando, 2026-10-25): gross, counted sacks, humidity and
# damage, with PurchaseCalculation. Results registered before used the
# proportion of the new state instead. The proportion and where it came
# from are kept, so the conversion never changes afterwards.
#
# A conversion in process is voided (never deleted) and its coffee goes
# back; a finished one can have its result removed, back to in process.
class CoffeeConversion < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  include DayLock
  locks_day :weighed_at, free: %w[finished_at finished_by_id output_gross_weight output_net_weight output_ratio output_ratio_source output_sacks output_tare output_humidity_percent output_damage_percent output_warehouse_id result_group]
  locks_day :finished_at
  live_updates :sales

  NUMBERING_LOCK_KEY = 7_301_005
  # What each state turns into.
  NEXT_STATE = { "cherry" => "wet_parchment", "wet_parchment" => "dry_parchment" }.freeze
  STATUSES = %w[in_process finished voided].freeze
  RATIO_SOURCES = %w[stock purchases default weighed].freeze
  MAX_WEIGHT = 1_000_000_000
  MAX_SACKS = 100_000

  # Where its coffee is taken from, and where the result comes into
  # (client, 2026-10-26): the same one unless chosen.
  belongs_to :warehouse
  belongs_to :output_warehouse, class_name: "Warehouse", optional: true
  # Where it is processed (client, 2026-10-26); the ones before have none.
  belongs_to :processing_site, optional: true
  # What processing it cost (client, 2026-10-26).
  has_many :processing_costs, -> { chronological }, dependent: :restrict_with_error, inverse_of: :coffee_conversion
  # Lots that took a share of what came out (Fernando, 2026-11-16).
  has_many :batch_conversions, class_name: "CoffeeBatchConversion", dependent: :restrict_with_error
  # The lots whose coffee went in (Fernando, 2026-11-16: «las lb brutas a
  # procesar deben ser tomadas desde las facturas»): its gross and net
  # pounds are theirs; a voided process lets them go.
  has_many :input_batches, -> { order(:number) }, class_name: "CoffeeBatch", foreign_key: :coffee_conversion_id,
                                                  dependent: :restrict_with_error, inverse_of: :processing
  # Its remission (Fernando, 2026-12-04): who takes the coffee and in what
  # vehicle, optional (some are processed here, some at third parties).
  belongs_to :driver, class_name: "StaffMember", optional: true
  belongs_to :vehicle, optional: true
  belongs_to :created_by, class_name: "User"
  belongs_to :finished_by, class_name: "User", optional: true
  belongs_to :voided_by, class_name: "User", optional: true

  normalizes :observations, with: FieldFormats::STRIP
  normalizes :driver_name, with: ->(value) { value.squish.presence }

  # Set while registering the result (Sales::ConversionResultsController).
  attr_accessor :finishing

  before_validation { self.warehouse ||= Warehouse.main! if new_record? }
  before_validation { self.output_warehouse ||= warehouse if finishing }
  before_validation :set_to_state
  before_validation { self.driver_name = nil if driver_id }
  before_validation :weigh_batches, if: -> { new_record? && @batch_ids }
  before_validation :weigh_input, if: -> { (new_record? || input_gross_weight_changed? || weighed_at_changed?) && !@batch_ids }
  before_validation :weigh_output, if: :finishing

  validates :from_state, inclusion: { in: NEXT_STATE.keys }
  validates :weighed_at, presence: true
  validates :weighed_at, :finished_at, not_in_future: true
  validates :input_gross_weight, numericality: { greater_than: 0, less_than: MAX_WEIGHT }
  # What it should give, in gross pounds of the new state per 100 that go
  # in: only a projection (client, 2026-10-26); the real one is weighed.
  validates :estimated_yield_percent, numericality: { greater_than: 0, less_than_or_equal_to: 100 }, on: :create
  validates :processing_site, presence: true, on: :create
  validates :input_humidity_percent, numericality: { greater_than_or_equal_to: 0, less_than: 100 }, allow_nil: true
  validates :observations, length: { maximum: 500 }
  # The sacks that go in, counted when sending it (Fernando, 2026-12-04);
  # the ones before have none.
  validates :input_sacks, numericality: { only_integer: true, greater_than: 0, less_than: MAX_SACKS }, on: :create
  validates :input_sacks, numericality: { only_integer: true, greater_than: 0, less_than: MAX_SACKS }, allow_nil: true
  validates :driver_name, length: { maximum: 120 }
  validate { errors.add(:driver, :not_a_driver) if will_save_change_to_driver_id? && driver && !driver.driver? }
  validate { errors.add(:vehicle, :inactive) if will_save_change_to_vehicle_id? && vehicle && !vehicle.active? }
  with_options if: :finishing do
    validates :finished_at, presence: true
    validates :output_gross_weight, numericality: { greater_than: 0, less_than: MAX_WEIGHT }
    validates :output_sacks, numericality: { only_integer: true, greater_than: 0, less_than: MAX_SACKS }
    validates :output_humidity_percent, numericality: { greater_than_or_equal_to: 0, less_than: 100 }
    validates :output_damage_percent, numericality: { greater_than_or_equal_to: 0, less_than: 100 }
  end
  validate :finished_after_weighed, if: :finishing
  validate :output_not_heavier, if: -> { finishing || (persisted? && (will_save_change_to_output_gross_weight? || will_save_change_to_input_gross_weight?)) }
  validate :lots_in_before_weighed, if: -> { @batch_ids || (persisted? && will_save_change_to_weighed_at?) }
  validate :result_in_before_its_lots_left, if: -> { persisted? && will_save_change_to_finished_at? && finished_at }
  validate :keeps_its_lots, if: -> { persisted? && (will_save_change_to_output_gross_weight? || will_save_change_to_output_net_weight? || will_save_change_to_output_warehouse_id?) }
  validate :warehouses_active
  validate :coffee_in_stock, on: :create
  # After the first count, never more than there is (Fernando, 2026-11-18).
  validate :within_stock, if: -> { new_record? || will_save_change_to_input_net_weight? || will_save_change_to_input_gross_weight? || will_save_change_to_weighed_at? || will_save_change_to_warehouse_id? }
  validate :batches_fit, on: :create
  after_create :take_batches, if: -> { @batch_ids }

  before_create :assign_number

  scope :active, -> { where(voided_at: nil) }
  scope :in_process, -> { active.where(finished_at: nil) }
  scope :finished, -> { active.where.not(finished_at: nil) }
  scope :newest_first, -> { order(number: :desc) }

  def self.with_status(status)
    case status
    when "in_process" then in_process
    when "finished" then finished
    when "voided" then where.not(voided_at: nil)
    else all
    end
  end

  # [net/gross proportion, where it came from] of a state on a day.
  def self.ratio_for(state, date)
    row = CoffeeStock.new(date).row(state)
    return [ (row.stock / row.gross_stock).round(6), "stock" ] if row.gross_stock.positive? && row.stock.positive?

    purchases = Purchase.active.where(coffee_state: state)
    gross = purchases.sum(:gross_weight)
    net = purchases.sum(:net_weight)
    return [ (net / gross).round(6), "purchases" ] if gross.positive? && net.positive?

    [ default_ratio(state), "default" ]
  end

  # From the purchase form's starting values.
  def self.default_ratio(state)
    inputs = PurchaseDefaults.inputs_for(state)
    inputs[:yield_factor] || (1 - BigDecimal(inputs[:humidity_percent].to_s) / 100)
  end

  # Lempiras its processing cost, by conversion id: they add to the value
  # of the coffee that came out (CoffeeLots).
  def self.processing_costs_by_conversion = ProcessingCost.group(:coffee_conversion_id).sum(:amount)

  # The estimate a new process starts with (site settings): 37.95 % of
  # cherry's gross as wet parchment, 50 % of wet parchment's when dried.
  def self.default_yield_percent(from_state)
    setting = SiteSetting.current
    from_state == "cherry" ? setting.cherry_yield_percent : setting.drying_yield_percent
  end

  # What processes of a state really gave, all together: gross pounds that
  # came out per 100 that went in (nil without finished ones).
  def self.average_yield_percent(from_state)
    finished = self.finished.where(from_state:)
    went_in = finished.sum(:input_gross_weight)
    (finished.sum(:output_gross_weight) * 100 / went_in).round(2) if went_in.positive?
  end

  def self.human_state(state) = Purchase.human_attribute_name("coffee_state/#{state}")
  # «Uva → Pergamino húmedo»
  def self.human_process(from_state) = "#{human_state(from_state)} → #{human_state(NEXT_STATE[from_state])}"

  def display_number = format("%04d", number)
  # The employee chosen wins over a name typed.
  def driver_label = driver&.full_name || driver_name
  def audit_label = "#{display_number} · #{human_from_state} → #{human_to_state}"

  def human_from_state = self.class.human_state(from_state)
  def human_to_state = self.class.human_state(to_state)
  def human_status = I18n.t("sales.coffee_conversions.statuses.#{status}")

  def voided? = voided_at.present?
  def finished? = !voided? && finished_at.present?
  def in_process? = !voided? && finished_at.nil?

  def status
    if voided? then "voided"
    elsif finished? then "finished"
    else "in_process"
    end
  end

  def input_quintals = PurchaseCalculation.quintals(input_net_weight)
  def output_quintals = output_net_weight && PurchaseCalculation.quintals(output_net_weight)

  # Net pounds that came out minus the ones that went in (Fernando,
  # 2026-10-25): below zero, the coffee gave less than what was paid for.
  def net_difference = output_net_weight && (output_net_weight - input_net_weight)
  def net_difference_percent = net_difference && input_net_weight.positive? ? (net_difference / input_net_weight * 100).round(1) : nil
  # The gross pounds it should give (nil for the ones before estimates).
  def estimated_output_gross = estimated_yield_percent && (input_gross_weight * estimated_yield_percent / 100).round(2)

  # What it really gave: gross pounds out per 100 in.
  def output_yield_percent = output_gross_weight && input_gross_weight.positive? ? (output_gross_weight * 100 / input_gross_weight).round(2) : nil

  # Real − estimated gross pounds: below zero, it gave less than expected.
  def estimate_difference = output_gross_weight && estimated_output_gross && (output_gross_weight - estimated_output_gross)

  # Shrink (merma): the gross pounds lost between going in and coming out.
  def shrink_weight = output_gross_weight && (input_gross_weight - output_gross_weight)
  def shrink_percent = shrink_weight && input_gross_weight.positive? ? (shrink_weight * 100 / input_gross_weight).round(2) : nil

  def costs_total = processing_costs.sum(:amount)

  # What the coffee being processed cost (David, 2026-12-17: «el costo
  # total del café que se está procesando»; Fernando: «lo que se invirtió
  # de dinero más los gastos»): what was paid to the producers for the
  # coffee that went in, what that coffee already carried (haulers'
  # commission, costs of earlier processes) and its processing costs.
  Cost = Data.define(:coffee, :carried, :processing, :pounds) do
    def total = coffee + carried + processing
    # Per net pound: of what came out once finished, else of what went in.
    def per_pound = pounds.to_d.positive? ? (total / pounds).round(2) : nil
  end

  # { conversion id => Cost }, replaying the lots once.
  def self.costs_for(conversions, lots: CoffeeLots.new)
    conversions = conversions.to_a
    processing = ProcessingCost.where(coffee_conversion_id: conversions.map(&:id)).group(:coffee_conversion_id).sum(:amount)
    conversions.reject(&:voided?).to_h do |conversion|
      taken = lots.portions_for(conversion)
      [ conversion.id, Cost.new(coffee: taken.sum(0.to_d, &:purchase_value).round(2), carried: taken.sum(0.to_d, &:costs).round(2),
                                processing: processing.fetch(conversion.id, 0).to_d,
                                pounds: conversion.finished? ? conversion.output_net_weight : conversion.input_net_weight) ]
    end
  end

  def cost = self.class.costs_for([ self ])[id]

  # Its total cost, as a list sorts it (CoffeeConversionFilter): set for
  # the whole list at once; a voided one has none.
  attr_writer :listed_cost
  def listed_cost = defined?(@listed_cost) ? @listed_cost : cost&.total

  # Lempiras of processing per net pound that came out.
  def cost_per_output_pound = output_net_weight.to_d.positive? && costs_total.positive? ? (costs_total / output_net_weight).round(2) : nil

  # Pounds the damage took off what came out, as in a purchase.
  def output_damage_weight
    return 0 unless output_weighed? && to_state != "cherry"

    PurchaseCalculation.new(coffee_state: to_state, gross_weight: output_gross_weight, price_per_pound: 0, humidity_percent: output_humidity_percent,
                            damage_percent: output_damage_percent, counted_sacks: output_sacks).damage_weight.to_d
  end

  # The result was weighed with humidity and damage (not with the stock's proportion).
  def output_weighed? = output_ratio_source == "weighed"

  # Voids a conversion in process: its coffee goes back to its state. Not
  # with costs registered: that money was spent (remove them first).
  def void!(user)
    raise ActiveRecord::RecordInvalid, tap { errors.add(:base, :finished) } unless in_process?
    raise ActiveRecord::RecordInvalid, tap { errors.add(:base, :has_costs) } if processing_costs.exists?

    transaction do
      input_batches.each { it.update!(processing: nil) }
      update!(voided_at: Time.current, voided_by: user)
    end
  end

  # The lots chosen in «Procesar café».
  def batch_ids = @batch_ids || input_batch_ids

  def batch_ids=(ids)
    @batch_ids = Array(ids).compact_blank.map(&:to_i).uniq
  end

  # The processes whose result was registered together with this one
  # (ConversionGroupResult), itself included; just itself otherwise.
  def result_mates = result_group ? self.class.where(result_group:).order(:number).to_a : [ self ]

  # Takes the result off: back to in process. One registered together with
  # others takes theirs off too (they were weighed as one).
  def reopen_with_mates!
    transaction { result_mates.each(&:reopen!) }
  end

  # Takes the result off: back to in process.
  def reopen!
    raise ActiveRecord::RecordInvalid, tap { errors.add(:base, :not_finished) } unless finished?
    raise ActiveRecord::RecordInvalid, tap { errors.add(:base, :output_costs) } if processing_costs.exists?(weight_side: "output")
    raise ActiveRecord::RecordInvalid, tap { errors.add(:base, :in_lots) } if batch_conversions.exists?

    self.finishing = false
    update!(finished_at: nil, finished_by: nil, output_warehouse: nil, output_gross_weight: nil, output_net_weight: nil, output_ratio: nil, output_ratio_source: nil,
            output_sacks: nil, output_tare: nil, output_humidity_percent: nil, output_damage_percent: nil, result_group: nil)
  end

  private
    # What came out is in lots: it does not change (take it out of them first).
    def keeps_its_lots
      errors.add(:base, :in_lots) if batch_conversions.exists?
    end

    def set_to_state
      self.to_state = NEXT_STATE[from_state]
    end

    def weigh_input
      return unless from_state.in?(NEXT_STATE.keys) && weighed_at && input_gross_weight.to_d.positive?

      self.input_ratio, self.input_ratio_source = self.class.ratio_for(from_state, weighed_at.to_date)
      self.input_net_weight = (input_gross_weight * input_ratio).round(2)
    end

    # Its pounds are its lots': gross and net as their invoices and processes give them.
    def weigh_batches
      chosen = CoffeeBatch.where(id: @batch_ids).to_a
      totals = CoffeeBatch::Totals.by_batch(chosen.map(&:id))
      gross = chosen.sum { totals.fetch(it.id, CoffeeBatch::Totals.zero).gross }
      net = chosen.sum { totals.fetch(it.id, CoffeeBatch::Totals.zero).net }
      self.input_gross_weight = gross.round(2)
      self.input_net_weight = net.round(2)
      self.input_ratio = gross.positive? ? (net / gross).round(6) : nil
      self.input_ratio_source = "batches"
    end

    # Drying only loses weight (Fernando, 2026-11-18): what comes out never
    # weighs more than what went in, in gross pounds.
    def output_not_heavier
      return unless output_gross_weight && input_gross_weight
      return if output_gross_weight.to_d <= input_gross_weight.to_d

      errors.add(:output_gross_weight, :heavier_than_input, gross: ActiveSupport::NumberHelper.number_to_rounded(input_gross_weight, precision: 2, delimiter: ","))
    end

    # Its lots carry only coffee that was in the warehouse when it was weighed.
    def lots_in_before_weighed
      return unless weighed_at

      ids = @batch_ids || input_batches.ids
      CoffeeBatch.late_for(ids, weighed_at.in_time_zone).each { |batch, entered| errors.add(:base, CoffeeBatch.late_message(batch, entered, self)) }
    end

    # A result already in lots that left cannot come out after they left.
    def result_in_before_its_lots_left
      CoffeeBatch.where(id: batch_conversions.select(:coffee_batch_id)).includes(:shipment, :processing).find_each do |batch|
        next unless batch.taken? && CoffeeBatch.after?(finished_at, batch.taken_at)

        errors.add(:base, CoffeeBatch.late_message(batch, finished_at, batch.taker))
      end
    end

    def batches_fit
      return unless @batch_ids

      chosen = CoffeeBatch.where(id: @batch_ids).to_a
      errors.add(:base, :no_batches) if @batch_ids.empty?
      errors.add(:base, :batches_gone) if chosen.size != @batch_ids.size
      chosen.each do |batch|
        if batch.taken?
          errors.add(:base, :batch_taken, batch: batch.label)
        elsif batch.closed?
          errors.add(:base, :batch_closed, batch: batch.label)
        elsif batch.coffee_state != from_state || batch.warehouse_id != warehouse&.id
          errors.add(:base, :batch_other_coffee, batch: batch.label)
        end
      end
    end

    def take_batches
      CoffeeBatch.where(id: @batch_ids, shipment_id: nil, coffee_conversion_id: nil).find_each { it.update!(processing: self) }
      @batch_ids = nil
    end

    def weigh_output
      self.output_damage_percent ||= 0 # empty counts as 0 %, as in purchases
      return unless to_state && output_gross_weight.to_d.positive? && output_sacks.to_i.positive? && output_humidity_percent.present?

      calculation = PurchaseCalculation.new(coffee_state: to_state, gross_weight: output_gross_weight, price_per_pound: 0,
                                            humidity_percent: output_humidity_percent, damage_percent: output_damage_percent,
                                            counted_sacks: output_sacks)
      self.output_tare = calculation.tare
      self.output_net_weight = calculation.net_weight
      self.output_ratio = (calculation.net_weight / output_gross_weight).round(6)
      self.output_ratio_source = "weighed"
    end

    def finished_after_weighed
      errors.add(:finished_at, :before_weighed) if finished_at && weighed_at && finished_at < weighed_at
    end

    def warehouses_active
      errors.add(:warehouse, :inactive) if will_save_change_to_warehouse_id? && warehouse && !warehouse.active?
      errors.add(:output_warehouse, :inactive) if will_save_change_to_output_warehouse_id? && output_warehouse && !output_warehouse.active?
      errors.add(:processing_site, :inactive) if will_save_change_to_processing_site_id? && processing_site && !processing_site.active?
      # Each kind of process has its own places (client, 2026-10-30).
      if will_save_change_to_processing_site_id? && processing_site && from_state && !processing_site.processes?(from_state)
        errors.add(:processing_site, :other_process)
      end
    end

    # With no coffee of that state in the warehouse, nothing goes to be
    # processed (client, 2026-10-30). Weighing more than there is still
    # only warns (Fernando, 2026-10-25).
    # Cherry is checked in gross pounds (Fernando, 2026-11-22), as the form
    # already warns (conversion_preview_controller.js).
    def within_stock
      if from_state == "cherry"
        before = [ weighed_at_in_database, input_gross_weight_in_database ] if persisted? && voided_at.nil?
        StockGuard.check(self, coffee_state: from_state, warehouse:, at: weighed_at, net: input_gross_weight, before:, side: :gross)
      else
        before = [ weighed_at_in_database, input_net_weight_in_database ] if persisted? && voided_at.nil?
        StockGuard.check(self, coffee_state: from_state, warehouse:, at: weighed_at, net: input_net_weight, before:)
      end
    end

    def coffee_in_stock
      return unless warehouse && from_state.in?(NEXT_STATE.keys) && weighed_at

      available = CoffeeStock.new(weighed_at.to_date, warehouse:).row(from_state).gross_stock
      errors.add(:base, :no_stock, state: human_from_state, warehouse: warehouse.name) unless available.positive?
    end

    def assign_number
      self.class.connection.execute("SELECT pg_advisory_xact_lock(#{NUMBERING_LOCK_KEY})")
      self.number = (self.class.maximum(:number) || 0) + 1
    end
end
