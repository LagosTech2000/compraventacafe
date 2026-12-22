# One day of Comercialización: the trucks that left, the ones weighed at
# destination, the sales made, the payments collected and the stock at the
# end of the day. Voided records are left out.
class SalesDailyClose
  attr_reader :date

  def initialize(date)
    @date = date
  end

  def departed
    @departed ||= Shipment.owned.active.on(date).includes(:buyer, :active_sale_line, :sale).newest_first.to_a
  end

  def received
    @received ||= Shipment.owned.active.received_on_day(date).includes(:buyer, :active_sale_line, :sale, :parts, :shipment_return).newest_first.to_a
  end

  def sales
    @sales ||= Sale.owned.active.where(sold_on: date).includes(:buyer, :payments).newest_first.to_a
  end

  def payments
    @payments ||= SalePayment.where(paid_on: date).includes(sale: :buyer).joins(:sale).merge(Sale.owned.active).in_order.to_a
  end

  def summary = @summary ||= SaleSummary.new(Sale.owned.where(sold_on: date))
  def stock = @stock ||= CoffeeStock.new(date)

  # Shipments without the local scale count nothing here (Fernando, 2026-11-12).
  def departed_net = departed.sum { it.origin_net_weight.to_d }
  def departed_gross = departed.sum { it.origin_gross_weight.to_d }
  def departed_sacks = departed.sum { it.origin_sacks.to_i }
  # The difference compares only the ones with both scales.
  def received_origin_net = compared.sum(&:origin_net_weight)
  # Sold in parts (Fernando, 2026-12-19): every buyer's scale.
  def received_net = received.sum(&:weighed_net)
  def received_gross = received.sum { it.destination_gross_weight.to_d + it.active_parts.sum(0.to_d, &:destination_gross_weight) }
  # Sold in parts with coffee still to sell, nothing to compare yet.
  def compared = received.select(&:net_difference)
  def received_difference = compared.sum(&:net_difference)
  def collected = payments.sum(&:amount)

  def received_difference_percent
    received_origin_net.positive? ? (received_difference * 100 / received_origin_net).round(2) : nil
  end
end
