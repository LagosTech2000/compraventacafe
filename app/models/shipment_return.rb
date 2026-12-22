# What came back to a warehouse of a shipment sold in parts (Fernando,
# 2026-12-19: «lo que no se vende puede regresar a bodega»). Weighed on the
# local scale (gross, sacks, and humidity and damage or yield, like the
# shipment's own local scale), it comes into stock like a purchase: in the
# kárdex («Regreso de salida»), the stock and the lots, with its share of
# what the shipment's coffee cost (CoffeeLots). One per shipment; saved, the
# shipment has nothing more to sell.
#
# It is removed (never voided) while its day is open and the coffee is
# still in that warehouse (nothing took it afterwards).
class ShipmentReturn < ApplicationRecord
  include Auditable
  include LiveUpdates
  include DayLock
  live_updates :sales
  locks_day :returned_at

  belongs_to :shipment, inverse_of: :shipment_return
  belongs_to :warehouse
  belongs_to :created_by, class_name: "User"

  delegate :coffee_state, :cherry?, :human_coffee_state, to: :shipment

  validates :returned_at, presence: true
  validates :returned_at, not_in_future: true
  validates :gross_weight, numericality: { greater_than: 0, less_than: Shipment::MAX_WEIGHT }
  validates :sacks, numericality: { only_integer: true, greater_than: 0, less_than: Shipment::MAX_SACKS }
  validate :inputs_given
  validate :after_departure
  validate :warehouse_active, if: :will_save_change_to_warehouse_id?
  validate :shipment_open, on: :create

  before_validation :clear_unused_inputs
  before_validation :calculate

  after_create { shipment.finish_parts! }

  def audit_label = I18n.t("sales.shipment_returns.label", number: shipment&.display_number)
  def quintals = PurchaseCalculation.quintals(net_weight)

  # Still all there: nothing took it from that warehouse afterwards.
  def removable?
    return false if closed_day?

    CoffeeStock.new(warehouse:, at: Time.current).row(coffee_state).stock.to_d >= net_weight.to_d - StockGuard::EPSILON
  end

  # Removed: the shipment has coffee to sell again.
  def remove!
    transaction do
      unless removable?
        errors.add(:base, closed_day? ? :closed_day : :used)
        raise ActiveRecord::RecordInvalid, self
      end

      destroy!
      shipment.reopen_parts!
    end
  end

  private
    def closed_day?
      return false if Current.unlocked?

      (through = BusinessDayClose.locked_through) && returned_at.in_time_zone.to_date <= through
    end

    def clear_unused_inputs
      return unless shipment

      if cherry?
        self.humidity_percent = self.damage_percent = nil
      else
        self.damage_percent ||= 0
        self.yield_factor = nil
      end
    end

    def calculate
      return unless shipment && gross_weight.present? && sacks.present?

      inputs = cherry? ? [ yield_factor ] : [ humidity_percent, damage_percent ]
      return unless inputs.all?(&:present?)

      calculation = PurchaseCalculation.new(coffee_state:, gross_weight:, price_per_pound: 0, humidity_percent:, damage_percent:,
                                            yield_factor:, counted_sacks: sacks, tare_per_sack: PurchaseCalculation::TARE_PER_SACK)
      self.tare = calculation.tare
      self.net_weight = calculation.net_weight
    end

    def inputs_given
      return unless shipment

      if cherry?
        errors.add(:yield_factor, :invalid) unless yield_factor.present? && yield_factor.positive? && yield_factor <= 1
      else
        %w[humidity_percent damage_percent].each do |input|
          value = self[input]
          errors.add(input.to_sym, :invalid) unless value.present? && value >= 0 && value < 100
        end
      end
    end

    def after_departure
      return unless returned_at && shipment&.departed_at

      errors.add(:returned_at, :before_departure) if returned_at < shipment.departed_at
    end

    def warehouse_active
      errors.add(:warehouse, :inactive) if warehouse && !warehouse.active?
    end

    def shipment_open
      return unless shipment

      errors.add(:base, :shipment_closed) unless shipment.received? && !shipment.voided? && shipment.parts_finished_at.nil?
    end
end
