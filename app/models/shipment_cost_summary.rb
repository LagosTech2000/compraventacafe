# What a shipment cost (Fernando, 2026-11-12): the coffee of its lots (that
# share of what was paid to the producers for those purchases, Fernando,
# 2026-11-13; before, whole invoices), the haulers' commission of those
# purchases in the same share, the costs registered from it, the expenses
# of Control financiero assigned to it, the carrier's trip price and its
# share of the day's fuel dispatches (ShipmentFuel, 2026-12-21). Only
# sums of what is kept. Without lots the coffee's cost is missing:
# #complete? is false.
#
# Sold in parts (Fernando, 2026-12-19), what each part cost (#by_part): the
# coffee's cost by net pounds over its parts and what came back (that share
# went back to the warehouse with it), the costs of the whole shipment by
# net pounds over its parts, and the costs of that part only.
class ShipmentCostSummary
  PartCost = Data.define(:label, :net, :coffee, :shared, :own) do
    def total = coffee + shared + own
    def cost_per_pound = net.positive? ? (total / net).round(2) : nil
  end

  attr_reader :shipment

  def initialize(shipment)
    @shipment = shipment
  end

  def batches = @batches ||= shipment.coffee_batches.includes(:warehouse).to_a
  def complete? = batches.any?

  def totals = @totals ||= shipment.batch_totals || CoffeeBatch::Totals.zero
  def coffee = totals.value
  def hauler_commission = totals.hauler_commission
  def costs = @costs ||= shipment.costs.sum(:amount).to_d
  def expenses = @expenses ||= shipment.expenses.sum(:amount).to_d
  def trip_price = shipment.trip_price.to_d
  def fuel_shares = @fuel_shares ||= ShipmentFuel.for_shipments([ shipment ]).for(shipment)
  def fuel = fuel_shares.sum(0.to_d, &:amount)
  def other_costs = costs + expenses + trip_price + fuel
  def total = coffee + hauler_commission + other_costs

  # Lempiras per net pound that left (its lots' net; without lots, the local scale).
  def cost_per_pound
    net = shipment.stock_net_weight.to_d
    net.positive? ? (total / net).round(2) : nil
  end

  # Each part's cost, its own buyer's first; none when not sold in parts.
  def by_part = @by_part ||= part_costs

  private
    def part_costs
      parts = shipment.active_parts
      return [] unless shipment.sold_in_parts? && parts.any? && shipment.destination_net_weight

      rows = [ [ I18n.t("sales.shipment_parts.label", number: 1, buyer: shipment.buyer.name), shipment.destination_net_weight.to_d, nil ] ] +
             parts.map { [ it.label, it.destination_net_weight.to_d, it.id ] }
      sold = rows.sum(0.to_d) { it[1] }
      with_return = sold + shipment.returned_net
      own = shipment.costs.reorder(nil).where.not(shipment_part_id: nil).group(:shipment_part_id).sum(:amount)
      own.merge!(shipment.expenses.reorder(nil).where.not(shipment_part_id: nil).group(:shipment_part_id).sum(:amount)) { |_, a, b| a + b }
      shared = other_costs - own.values.sum(0.to_d)
      rows.map do |label, net, id|
        PartCost.new(label:, net:, coffee: with_return.positive? ? ((coffee + hauler_commission) * net / with_return).round(2) : 0.to_d,
                     shared: sold.positive? ? (shared * net / sold).round(2) : 0.to_d, own: own.fetch(id, 0).to_d)
      end
    end
end
