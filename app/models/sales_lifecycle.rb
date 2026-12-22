# Where a shipment is in Comercialización's flow (Fernando, 2026-10-23):
# the truck leaves (weighed on the local scale) → weighed at the buyer's →
# sold → collected.
class SalesLifecycle
  include LifecycleSteps

  STAGES = %w[shipped received sold paid].freeze

  # Its hint: what to do next (`hint.<key>`), its stage's unless said.
  def initialize(stage, hint: nil)
    super(stage)
    @hint = hint
  end

  def hint = @hint || stage

  def self.for_shipment(shipment)
    return for_parts(shipment) if shipment.sold_in_parts? && shipment.received?
    return for_sale(shipment.sale) if shipment.sold?

    new(shipment.received? ? "received" : "shipped")
  end

  # Split among buyers (Fernando, 2026-12-21): sold when every part is and
  # nothing is left; collected when all their sales are.
  def self.for_parts(shipment)
    return new("received", hint: "selling_parts") if shipment.selling?

    sales = [ shipment.sale, *shipment.active_parts.map(&:sale) ]
    return new("received", hint: "parts_unsold") if sales.any?(&:nil?)

    sales.all?(&:paid?) ? new("paid", hint: "parts_paid") : new("sold", hint: "parts_sold")
  end

  def self.for_sale(sale)
    new(sale.paid? ? "paid" : "sold")
  end
end
