# The company's fuel in the cost of the shipments (client, 2026-12-21: «se
# suman al costo de cada salida»; Fernando, the same day): each fuel
# dispatch (SupplyExit.dispatches, at its cost, SupplyExit#use_cost) is
# split among the shipments that left that day, by the net pounds that
# left (Shipment#stock_net_weight); the last one takes the cents of the
# rounding, so the shares add up to the dispatch. A day without shipments,
# it stays a general expense. Only from STARTS_ON («desde hoy»): the
# shipments of before keep their cost. Nothing is kept: it is calculated.
class ShipmentFuel
  STARTS_ON = Date.new(2026, 12, 21)

  # One shipment's share of one dispatch.
  Share = Data.define(:dispatch, :shipment, :amount)

  # The shares of the dispatches of the days given (all of the days of those shipments).
  def self.for_shipments(shipments) = new(days: shipments.filter_map { day_of(it) })

  def self.day_of(shipment)
    day = shipment.departed_at&.in_time_zone&.to_date
    day if day && day >= STARTS_ON
  end

  def initialize(days:)
    @days = days.uniq.select { it >= STARTS_ON }
  end

  def shares = @shares ||= calculate

  def for(shipment) = shares.select { it.shipment.id == shipment.id }
  def amount_for(shipment) = self.for(shipment).sum(0.to_d, &:amount)
  def of_dispatch(dispatch) = shares.select { it.dispatch.id == dispatch.id }

  private
    def calculate
      return [] if @days.empty?

      dispatches = SupplyExit.dispatches.where(exited_on: @days).includes(:lines).order(:id).to_a
      return [] if dispatches.empty?

      costs = Supply.average_costs(dispatches.flat_map { it.lines.map(&:supply_id) }.uniq)
      by_day = shipments_by_day(dispatches.map(&:exited_on).uniq)
      dispatches.flat_map { split(it, it.use_cost(costs), by_day.fetch(it.exited_on, [])) }
    end

    def split(dispatch, cost, shipments)
      weighed = shipments.map { [ it, it.stock_net_weight.to_d ] }.select { it[1].positive? }
      total = weighed.sum(0.to_d) { it[1] }
      return [] unless cost.positive? && total.positive?

      given = 0.to_d
      weighed.each_with_index.map do |(shipment, net), index|
        amount = index == weighed.size - 1 ? cost - given : (cost * net / total).round(2)
        given += amount
        Share.new(dispatch:, shipment:, amount:)
      end
    end

    def shipments_by_day(days)
      zone = ActiveRecord::Base.connection.quote(Time.zone.tzinfo.name)
      Shipment.active.where("(shipments.departed_at AT TIME ZONE 'UTC' AT TIME ZONE #{zone})::date IN (?)", days)
              .includes(coffee_batches: :warehouse).order(:departed_at, :id).to_a
              .group_by { it.departed_at.in_time_zone.to_date }
    end
end
