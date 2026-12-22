# Shipments list (Comercialización → Salidas). Voided ones only with the
# "voided" status; "over tolerance" keeps the ones whose scales differ
# more than the site's tolerance.
class ShipmentFilter < ListFilter
  STATUSES = %w[in_transit received selling sold voided].freeze

  field :from, :date
  field :to, :date
  field :season_year, :id
  field :q, :text
  field :buyer_id, :id
  field :carrier_id, :id
  field :vehicle_id, :id
  field :coffee_state, :choice, in: Purchase::COFFEE_STATES
  field :status, :choice, in: STATUSES
  field :over_tolerance, :choice, in: %w[1]
  # Shrink (Fernando, 2026-11-13): weight lost, weight gained, or no lots yet.
  SHRINKS = %w[loss gain no_batches].freeze
  field :shrink, :choice, in: SHRINKS

  DIFFERENCE_PERCENT = <<~SQL.squish.freeze
    CASE WHEN shipments.origin_net_weight > 0 AND shipments.destination_net_weight IS NOT NULL
    THEN (#{Shipment::COMPARED_NET_SQL} - shipments.origin_net_weight) * 100 / shipments.origin_net_weight END
  SQL

  SORTS = {
    number: "shipments.number", departed_at: "shipments.departed_at",
    buyer: { sql: text("buyers.name"), joins: :buyer },
    coffee_state: "shipments.coffee_state",
    origin_net: "shipments.origin_net_weight", sacks: "shipments.origin_sacks",
    destination_net: Shipment::WEIGHED_NET_SQL,
    difference: "#{Shipment::COMPARED_NET_SQL} - shipments.origin_net_weight",
    difference_percent: DIFFERENCE_PERCENT,
    status: %w[shipments.voided_at shipments.received_on],
    shrink: Shipment::SHRINK_GROSS_SQL
  }.freeze
  sorts(**SORTS)

  def apply(scope)
    scope = scope.on(from..to) if from || to
    scope = scope.where(season_year:) if season_year
    scope = search(scope) if q
    scope = scope.where(buyer_id:) if buyer_id
    scope = scope.where(carrier_id:) if carrier_id
    scope = scope.where(vehicle_id:) if vehicle_id
    scope = scope.where(coffee_state:) if coffee_state
    scope = status ? scope.with_status(status) : scope.active
    scope = scope.where("ABS(#{DIFFERENCE_PERCENT}) > ?", WeightTolerance.percent) if over_tolerance && WeightTolerance.percent
    scope = by_shrink(scope) if shrink
    scope.includes(:buyer, :active_sale_line, :sale, :parts, :shipment_return).newest_first
  end

  private
    def by_shrink(scope)
      case shrink
      when "loss" then ShrinkSummary.measurable(scope).where("#{Shipment::SHRINK_NET_SQL} > 0")
      when "gain" then ShrinkSummary.measurable(scope).where("#{Shipment::SHRINK_NET_SQL} < 0")
      else scope.where.not(id: CoffeeBatch.where.not(shipment_id: nil).select(:shipment_id))
      end
    end

    def search(scope)
      text = like(q)
      number = q.to_s.delete("^0-9").presence&.to_i
      conditions = scope.where(buyer_id: Buyer.where("buyers.name ILIKE ?", text).select(:id))
                        .or(scope.where(carrier_id: Carrier.where("carriers.name ILIKE ?", text).select(:id)))
                        .or(scope.where(vehicle_id: Vehicle.where("vehicles.plate ILIKE ?", text).select(:id)))
                        .or(scope.where("shipments.weight_note_number ILIKE ? OR shipments.driver_name ILIKE ?", text, text))
      number ? conditions.or(scope.where(number:)) : conditions
    end
end
