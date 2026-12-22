# A shipment in a sale, with its weights and amount as they were charged.
# Active while the sale is not voided. Sold whole, a shipment is in one
# active line at most; sold in parts (Fernando, 2026-12-19), each part is
# in one active line (shipment_part) and the shipment's own buyer's scale
# in another (unique indexes): never sold twice.
class SaleLine < ApplicationRecord
  include Auditable

  belongs_to :sale, inverse_of: :lines
  belongs_to :shipment, inverse_of: :sale_lines
  belongs_to :shipment_part, optional: true, inverse_of: :sale_lines

  validates :net_weight, :amount, numericality: { greater_than_or_equal_to: 0 }
  validates :origin_net_weight, numericality: { greater_than_or_equal_to: 0 }, allow_nil: true

  scope :active, -> { where(active: true) }
  # Of a shipment's own buyer's scale (not of a part).
  scope :own, -> { where(shipment_part_id: nil) }

  def audit_label = "#{sale&.display_number} · #{I18n.t("sales.shipments.show.title", number: shipment&.display_number)}"

  # What its buyer weighed: the part's scale, or the shipment's own.
  def weighed_net = shipment_part ? shipment_part.destination_net_weight : shipment.destination_net_weight
  def weighed_gross = shipment_part ? shipment_part.destination_gross_weight : shipment.destination_gross_weight
  def received_on = shipment_part ? shipment_part.received_on : shipment.received_on
  def weight_note_number = shipment_part ? shipment_part.weight_note_number : shipment.weight_note_number
  # The local net that goes with it (Shipment#local_share).
  def local_net = shipment.local_share(weighed_net)
end
