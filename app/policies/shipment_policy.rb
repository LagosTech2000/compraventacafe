# Weighed at destination or sold, a shipment is closed for everyone
# (Fernando, 2026-11-18): only a local scale left empty is completed. A
# voided one is kept only as a record. Weighing it at destination is
# editing it, once; to correct it, its buyer's scale is removed while in no
# sale. It is voided (never deleted) with the delete permission, while in
# no sale.
class ShipmentPolicy < ApplicationPolicy
  self.module_key = "sales"
  self.submodule_key = "shipments"

  # The driver's card beside the shipment form: whoever can fill the form.
  def driver_card? = create? || can?(:update)

  def update?
    super && open?
  end

  # The main user edits the buyer's scale of a weighed or sold shipment too
  # (Fernando, 2026-11-23); its sale is recalculated.
  def receive?
    can?(:update) && (!record.is_a?(Shipment) || !(record.voided? || (record.received? && !unlocked?)))
  end

  # Empties the local scale: an administrator (like «Sin báscula local»),
  # while it is on its way.
  def remove_origin? = update? && user.admin? && (!record.is_a?(Shipment) || !(record.origin_missing? || record.received?))

  # Removes the buyer's scale: while in no sale (the sale charges it). How a
  # weighed shipment is corrected.
  def remove_destination? = can?(:update) && (!record.is_a?(Shipment) || (!record.voided? && record.received? && !record.sold?))

  # Writes why a difference passes its tolerance: like its observations,
  # also once weighed or sold; not voided.
  def explain? = can?(:update) && (!record.is_a?(Shipment) || !record.voided?)

  # Sold in parts (Fernando, 2026-12-19): weighed at destination, with
  # coffee still to sell (a part, what came back, «Ya no queda más»).
  def sell_parts? = can?(:update) && (!record.is_a?(Shipment) || (record.received? && !record.voided? && record.parts_finished_at.nil? && record.shipment_return.nil?))
  def finish_parts? = sell_parts? && (!record.is_a?(Shipment) || record.sold_in_parts?)
  # «Todavía queda café»: closed without what came back.
  def reopen_parts? = can?(:update) && (!record.is_a?(Shipment) || (record.sold_in_parts? && record.parts_finished_at.present? && record.shipment_return.nil? && !record.voided?))
  # «Repartir el camión» (Fernando, 2026-12-21): its buyers in one screen,
  # before or after it was weighed at destination, while coffee is left.
  def split? = can?(:update) && (!record.is_a?(Shipment) || (!record.voided? && record.parts_finished_at.nil? && record.shipment_return.nil? &&
                                                             (record.received? || receive?)))
  def remove_return? = can?(:update) && (!record.is_a?(Shipment) || (record.shipment_return.present? && !record.voided?))

  def destroy?
    false
  end

  def void?
    can?(:destroy) && (!record.is_a?(Shipment) || record.voidable?)
  end

  private
    # Weighed or sold, it is not changed, except to complete a local scale
    # left empty (Fernando, 2026-11-12).
    def open?
      unlocked? || !record.is_a?(Shipment) || !(record.voided? || ((record.sold? || record.received?) && !record.origin_missing?))
    end
end
