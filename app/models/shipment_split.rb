# «Repartir el camión» (Fernando, 2026-12-21: one screen instead of a part
# at a time). A shipment sold in parts: every buyer in one row, each with
# its own scale, weight note and price, sold at once, and what is left at
# the end (to sell later, nothing more, or back to a warehouse). All of it
# is saved or none.
#
# Row 1 is the shipment's own buyer: weighed here when the shipment was not
# weighed at destination yet, or only sold when it was weighed and is in no
# sale. The other rows are ShipmentParts. Every sale is left to collect
# (pending): it is collected from the sale, like any other.
class ShipmentSplit
  include ActiveModel::Model

  RESTS = %w[later none return].freeze
  FIRST_FIELDS = %i[weight_note_number destination_gross_weight destination_sacks destination_humidity_percent
                    destination_damage_percent destination_yield_factor].freeze
  PART_FIELDS = %i[buyer_id weight_note_number destination_gross_weight destination_sacks destination_humidity_percent
                   destination_damage_percent destination_yield_factor].freeze
  PRICE_FIELDS = %i[price_unit quintal_pounds unit_price buyer_document_number].freeze
  RETURN_FIELDS = %i[warehouse_id gross_weight sacks humidity_percent damage_percent yield_factor].freeze

  attr_reader :shipment, :user, :received_on, :first, :rows, :rest, :back, :sales

  def initialize(shipment:, user:, params: nil)
    @shipment = shipment
    @user = user
    @sales = []
    params ? assign(params) : defaults
  end

  # Not weighed at destination yet: row 1 is weighed here.
  def weigh_first? = !shipment.received?
  # Row 1 in no sale: sold here.
  def sell_first? = !shipment.sold?

  # The buyer's inputs of the shipment's own scale, or the local ones.
  def input(name) = shipment["destination_#{name}"] || shipment["origin_#{name}"]

  def save
    return false unless filled?

    Shipment.transaction do
      shipment.lock!
      raise ActiveRecord::Rollback unless save_first && save_rows && save_rest

      true
    end || false
  end

  private
    def defaults
      @received_on = Time.zone.today
      @first = { price_unit: "quintal", quintal_pounds: Sale::QUINTAL_POUNDS }
      @rows = []
      @rest = "later"
      @back = { warehouse_id: shipment.warehouse_id, humidity_percent: input(:humidity_percent),
                damage_percent: input(:damage_percent), yield_factor: input(:yield_factor) }
    end

    def assign(params)
      @received_on = params[:received_on].presence
      @first = params.fetch(:first, {}).permit(*FIRST_FIELDS, *PRICE_FIELDS).to_h.symbolize_keys
      @rows = params.fetch(:rows, {}).values.map { it.permit(*PART_FIELDS, *PRICE_FIELDS).to_h.symbolize_keys }
                    .reject { |row| row.except(:price_unit, :quintal_pounds, :destination_humidity_percent, :destination_damage_percent, :destination_yield_factor).values.all?(&:blank?) }
      @rest = params[:rest].presence_in(RESTS) || "later"
      @back = params.fetch(:back, {}).permit(*RETURN_FIELDS).to_h.symbolize_keys
    end

    # Something to save: a row to weigh or sell, or what is left.
    def filled?
      return true if weigh_first? || sell_first? || rows.any? || rest != "later"

      errors.add(:base, :nothing)
      false
    end

    def save_first
      shipment.sold_in_parts = true
      if weigh_first?
        shipment.assign_attributes(first.slice(*FIRST_FIELDS).merge(received_on:))
        shipment.receiving = true
      end
      return copy_errors(shipment, label(1, shipment.buyer)) unless shipment.save
      return true unless sell_first?

      sell(label(1, shipment.buyer), first, buyer: shipment.buyer, shipment_ids: [ shipment.id ], sold_on: shipment.received_on)
    end

    def save_rows
      rows.each.with_index(2 + shipment.active_parts.size).all? do |row, number|
        part = shipment.parts.build(row.slice(*PART_FIELDS).merge(received_on:, created_by: user))
        row_label = label(number, part.buyer)
        next copy_errors(part, row_label) unless part.save

        sell(row_label, row, buyer: part.buyer, part_ids: [ part.id ], sold_on: part.received_on)
      end
    end

    def save_rest
      case rest
      when "none" then shipment.finish_parts!
      when "return"
        coffee_return = shipment.build_shipment_return(back.merge(returned_at: Time.current.change(sec: 0), created_by: user))
        return copy_errors(coffee_return, ShipmentReturn.model_name.human) unless coffee_return.save
      end
      true
    end

    def sell(row_label, price, buyer:, sold_on:, shipment_ids: [], part_ids: [])
      result = SaleIssuer.new(buyer:, shipment_ids:, part_ids:, user:,
                              sale: { sold_on:, **price.slice(*PRICE_FIELDS) }).call
      return copy_errors(result.sale, row_label) unless result.success?

      sales << result.sale
      true
    end

    def label(number, buyer) = I18n.t("sales.shipment_splits.row", number:, buyer: buyer&.name || "—")

    def copy_errors(record, prefix)
      record.errors.full_messages.each { errors.add(:base, :row_error, row: prefix, detail: it) }
      false
    end
end
