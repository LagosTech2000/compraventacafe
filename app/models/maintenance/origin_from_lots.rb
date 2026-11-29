module Maintenance
  # shipments:origin_from_lots — the shipments saved without the local scale
  # before 2026-11-29 take their lots' weight (Fernando: «sí, con tarea»),
  # as the new ones do: local gross and net = their lots', no shrink, and
  # their sale (if any) recalculated with that net. Their sacks stay empty.
  # Only the ones with lots; undone what nobody changed since.
  class OriginFromLots < Task
    self.key = "shipments:origin_from_lots"
    self.tier = :fill
    self.area = :sales

    def sections
      found = candidates
      lines = [ t(:found, count: found.size) ]
      lines += found.first(LINES).map do |shipment, gross, net|
        t(:line, number: shipment.display_number, date: day(shipment.departed_at.in_time_zone), gross: pounds(gross), net: pounds(net),
                 sale: shipment.sale ? t(:with_sale, number: shipment.sale.display_number) : "")
      end
      [ section(t(:title_section), found.any? ? "warn" : "ok", lines) ]
    end

    def apply!
      changed = candidates.filter_map do |shipment, gross, net|
        shipment.lock!
        next unless shipment.origin_net_weight.nil?

        shipment.assign_attributes(origin_gross_weight: gross, origin_net_weight: net, origin_from_lots: true, origin_weight_mode: "single")
        shipment.save!(validate: false)
        [ shipment.id, gross.to_s, net.to_s ]
      end
      { "shipments" => changed }
    end

    def sections_after_apply(changes)
      [ section(t(:title_section), "ok", [ t(:done, count: changes["shipments"].size) ]) ]
    end

    def self.revert!(changes)
      changes["shipments"].count do |id, _gross, net|
        shipment = Shipment.lock.find_by(id:)
        next false unless shipment&.origin_from_lots? && shipment.origin_net_weight.to_d == net.to_d

        shipment.assign_attributes(origin_gross_weight: nil, origin_net_weight: nil, origin_from_lots: false)
        shipment.save!(validate: false)
      end
    end

    private
      # [shipment, gross, net] of the active ones without the local scale that have lots.
      def candidates
        shipments = Shipment.active.where(origin_net_weight: nil).where(id: CoffeeBatch.where.not(shipment_id: nil).select(:shipment_id))
                            .includes(:coffee_batches, :sale).order(:departed_at, :id).to_a
        totals = CoffeeBatch::Totals.by_batch(shipments.flat_map(&:coffee_batch_ids))
        shipments.map do |shipment|
          lots = shipment.coffee_batch_ids.map { totals.fetch(it, CoffeeBatch::Totals.zero) }
          [ shipment, lots.sum(0.to_d, &:gross).round(2), lots.sum(0.to_d, &:net).round(2) ]
        end
      end
  end
end
