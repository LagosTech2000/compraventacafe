# The coffee in stock lot by lot (client, 2026-10-26): what came in (a
# purchase, or the result of a conversion) and how much of it is left,
# where, and since when.
#
# Every move is replayed in the order it happened, up to a moment (now by
# default). Coffee leaves the oldest lots first (client: «se priorizan las
# compras más viejas»), counted in net pounds: shipments by their local
# net, conversions by the net that went in, transfers by their net. A
# shipment with lots of purchased coffee (CoffeeBatch, Fernando,
# 2026-11-13) takes instead that share of each of their purchases; what is
# no longer there of one comes from the oldest. What a
# lot loses of its sacks, damage and value goes with the share of net
# pounds taken (decision of implementation, pending to confirm). A transfer
# moves parts of lots to the other warehouse; each part keeps where it came
# from and its date.
#
# Nothing is stored: voiding or correcting a move changes the lots at once.
# Taking more than there is leaves a part without a lot (`shortfall`), as
# the stock may go below zero.
#
# A physical count's adjustment (StockCount, Fernando, 2026-11-18): less
# than the system said takes from the oldest lots (its value is the loss in
# lempiras); more comes in as a lot of its own, with no cost. Decisions of
# implementation, pending the client's confirmation.
#
# What came back of a shipment sold in parts (ShipmentReturn, Fernando,
# 2026-12-19) comes in as a lot of its own, with the share of what the
# shipment took in proportion to its net pounds (confirmed by
# Fernando, 2026-12-21).
#
# Value (client, 2026-10-26, «Valor del inventario»): what was paid to the
# producers (the purchase's total) plus what was added to it: the hauler's
# commission of the purchase and, on a conversion's result, the cost of
# what went in plus the processing costs. Fuel, staff and vehicle upkeep
# are pending (question 23).
class CoffeeLots
  EPSILON = BigDecimal("0.005")
  # Same moment: what comes in first.
  ORDER = { purchase: 0, result: 1, transfer: 2, input: 3, shipment: 4, late_result: 5, count: 6, return: 7 }.freeze

  class Lot
    attr_reader :source, :coffee_state, :warehouse_id, :entered_at, :net_in, :gross_in, :transfer
    attr_accessor :net, :gross, :sacks, :damage, :purchase_value, :costs

    # gross: its gross pounds (Fernando, 2026-11-13: gross first), which go
    # with the net taken, in the same share.
    def initialize(source:, coffee_state:, warehouse_id:, entered_at:, net:, sacks:, damage:, purchase_value:, costs:, gross: 0, transfer: nil)
      @source = source
      @coffee_state = coffee_state
      @warehouse_id = warehouse_id
      @entered_at = entered_at
      @net_in = @net = net.to_d
      @gross_in = @gross = gross.to_d
      @sacks = sacks.to_d
      @damage = damage.to_d
      @purchase_value = purchase_value.to_d
      @costs = costs.to_d
      @transfer = transfer
    end

    def purchase? = source.is_a?(Purchase)
    def count? = source.is_a?(StockCount)
    def return? = source.is_a?(ShipmentReturn)
    def value = purchase_value + costs
    def quintals = PurchaseCalculation.quintals(net)
    def left? = net > EPSILON
    def human_coffee_state = Purchase.human_attribute_name("coffee_state/#{coffee_state}")
    def key = [ source.class.name.underscore, source.id, transfer&.id ].compact.join("_")

    # Hours since it came in (into the business: a transferred part keeps
    # the date of its purchase or conversion).
    def hours(now = Time.current) = ((now - entered_at) / 1.hour).floor
    def days(now = Time.current) = (now.to_date - entered_at.in_time_zone.to_date).to_i

    # Takes up to `amount` net pounds: a Portion with its share of the rest.
    def take(amount)
      taken = [ amount, net ].min
      share = net.positive? ? taken / net : 0
      portion = Portion.new(lot: self, net: taken, gross: (gross * share).round(2), sacks: (sacks * share).round(4), damage: (damage * share).round(2),
                            purchase_value: (purchase_value * share).round(2), costs: (costs * share).round(2))
      self.net -= taken
      self.gross -= portion.gross
      self.sacks -= portion.sacks
      self.damage -= portion.damage
      self.purchase_value -= portion.purchase_value
      self.costs -= portion.costs
      portion
    end
  end

  # What a move took from one lot (lot nil: taken with no lot to take from).
  Portion = Data.define(:lot, :net, :gross, :sacks, :damage, :purchase_value, :costs) do
    def value = purchase_value + costs
    def shortfall? = lot.nil?
  end

  Totals = Data.define(:net, :gross, :sacks, :damage, :purchase_value, :costs, :count) do
    def value = purchase_value + costs
    def quintals = PurchaseCalculation.quintals(net)
    # Lempiras per net pound; nil without coffee.
    def cost_per_pound = net.positive? ? (value / net).round(2) : nil
  end

  attr_reader :at

  # Loads what the screens show of each lot's origin (the producer of a
  # purchase), in one go.
  def self.preload(lots)
    purchases = lots.map(&:source).grep(Purchase)
    ActiveRecord::Associations::Preloader.new(records: purchases, associations: { producer: :person }).call if purchases.any?
    lots
  end

  def initialize(at: Time.current)
    @at = at
  end

  # Lots with coffee left, the oldest first.
  def lots(coffee_state: nil, warehouse_id: nil)
    replay
    @queues.flat_map { |(state, warehouse), queue| coffee_state.in?([ nil, state ]) && warehouse_id.in?([ nil, warehouse ]) ? queue.select(&:left?) : [] }
           .sort_by { [ it.entered_at, it.source.id ] }
  end

  def totals(lots) = Totals.new(net: lots.sum(0.to_d, &:net), gross: lots.sum(0.to_d, &:gross), sacks: lots.sum(0.to_d, &:sacks), damage: lots.sum(0.to_d, &:damage),
                                purchase_value: lots.sum(0.to_d, &:purchase_value), costs: lots.sum(0.to_d, &:costs), count: lots.size)

  # What a shipment, a conversion (what went in) or a transfer took, lot by lot.
  def portions_for(record)
    replay
    @portions[[ record.class.name, record.id ]] || []
  end

  # What is being converted: the portions of the conversions not finished yet.
  def in_process(warehouse_id: nil)
    replay
    @in_process.select { |conversion| warehouse_id.nil? || conversion.warehouse_id == warehouse_id }
               .flat_map { portions_for(it) }
  end

  private
    def replay
      return if @queues

      @queues = Hash.new { |hash, key| hash[key] = [] }
      @portions = {}
      @in_process = []
      events.sort_by { |time, order, id, _| [ time, order, id ] }.each { |*, apply| apply.call }
    end

    def events
      purchase_events + conversion_events + transfer_events + shipment_events + count_events + return_events
    end

    # What came back: a lot with its share of what the shipment took.
    def return_events
      ShipmentReturn.joins(:shipment).merge(Shipment.active).where(returned_at: ..at).includes(:shipment).map do |back|
        [ back.returned_at, ORDER[:return], back.id, lambda {
          taken = portions_for(back.shipment)
          net = taken.sum(0.to_d, &:net)
          share = net.positive? ? [ back.net_weight.to_d / net, 1 ].min : 0
          add(Lot.new(source: back, coffee_state: back.shipment.coffee_state, warehouse_id: back.warehouse_id, entered_at: back.returned_at,
                      net: back.net_weight, gross: back.gross_weight, sacks: back.sacks, damage: (taken.sum(0.to_d, &:damage) * share).round(2),
                      purchase_value: (taken.sum(0.to_d, &:purchase_value) * share).round(2), costs: (taken.sum(0.to_d, &:costs) * share).round(2)))
        } ]
      end
    end

    def purchase_events
      Purchase.active.where(purchased_at: ..at)
              .select(:id, :purchased_at, :coffee_state, :warehouse_id, :net_weight, :gross_weight, :sacks, :damage_weight, :total, :hauler_commission, :producer_id)
              .map do |purchase|
        [ purchase.purchased_at, ORDER[:purchase], purchase.id, lambda {
          add(Lot.new(source: purchase, coffee_state: purchase.coffee_state, warehouse_id: purchase.warehouse_id, entered_at: purchase.purchased_at,
                      net: purchase.net_weight, gross: purchase.gross_weight, sacks: purchase.sacks, damage: purchase.damage_weight, purchase_value: purchase.total,
                      costs: purchase.hauler_commission))
        } ]
      end
    end

    def conversion_events
      costs = CoffeeConversion.processing_costs_by_conversion
      shares = batch_shares(:coffee_conversion_id)
      CoffeeConversion.active.where(weighed_at: ..at).flat_map do |conversion|
        # With lots (Fernando, 2026-11-16), its lots' share of each purchase or
        # process; without, its net, the oldest first.
        own = shares.select { |(conversion_id, _), _| conversion_id == conversion.id }.to_h { |(_, source), net| [ source, net ] }
        input = [ conversion.weighed_at, ORDER[:input], conversion.id, lambda {
          if own.any?
            take_from_purchases(conversion, conversion.from_state, conversion.warehouse_id, own)
          else
            take(conversion, conversion.from_state, conversion.warehouse_id, conversion.input_net_weight)
          end
        } ]
        finished = conversion.finished_at && conversion.finished_at <= at
        @in_process << conversion unless finished
        next [ input ] unless finished

        late = conversion.finished_at <= conversion.weighed_at
        result = [ late ? conversion.weighed_at : conversion.finished_at, ORDER[late ? :late_result : :result], conversion.id, lambda {
          taken = portions_for(conversion)
          add(Lot.new(source: conversion, coffee_state: conversion.to_state, warehouse_id: conversion.output_warehouse_id || conversion.warehouse_id,
                      entered_at: conversion.finished_at, net: conversion.output_net_weight, gross: conversion.output_gross_weight, sacks: conversion.output_sacks.to_i,
                      damage: conversion.output_damage_weight, purchase_value: taken.sum(0.to_d, &:purchase_value),
                      costs: taken.sum(0.to_d, &:costs) + costs.fetch(conversion.id, 0)))
        } ]
        [ input, result ]
      end
    end

    def transfer_events
      WarehouseTransfer.active.where(transferred_at: ..at).map do |transfer|
        [ transfer.transferred_at, ORDER[:transfer], transfer.id, lambda {
          take(transfer, transfer.coffee_state, transfer.from_warehouse_id, transfer.net_weight).each do |portion|
            next if portion.shortfall?

            add(Lot.new(source: portion.lot.source, coffee_state: transfer.coffee_state, warehouse_id: transfer.to_warehouse_id,
                        entered_at: portion.lot.entered_at, net: portion.net, gross: portion.gross, sacks: portion.sacks, damage: portion.damage,
                        purchase_value: portion.purchase_value, costs: portion.costs, transfer:))
          end
        } ]
      end
    end

    def shipment_events
      shares = batch_shares(:shipment_id)
      with_batches = shares.keys.map(&:first).uniq
      # Without the local scale (and without lots) it takes nothing yet (Fernando, 2026-11-12).
      Shipment.active.where(departed_at: ..at).where.not(origin_net_weight: nil).or(Shipment.active.where(departed_at: ..at, id: with_batches))
              .select(:id, :departed_at, :coffee_state, :warehouse_id, :origin_net_weight).map do |shipment|
        own = shares.select { |(shipment_id, _), _| shipment_id == shipment.id }.to_h { |(_, source), net| [ source, net ] }
        apply = if own.any?
          -> { take_from_purchases(shipment, shipment.coffee_state, shipment.warehouse_id, own) }
        else
          -> { take(shipment, shipment.coffee_state, shipment.warehouse_id, shipment.origin_net_weight) }
        end
        [ shipment.departed_at, ORDER[:shipment], shipment.id, apply ]
      end
    end

    # A count's adjustment: more comes in as a lot with no cost; less takes
    # from the oldest lots.
    def count_events
      StockCount.active.where(counted_at: ..at).where.not(net_weight: 0).map do |count|
        [ count.counted_at, ORDER[:count], count.id, lambda {
          if count.net_weight.positive?
            add(Lot.new(source: count, coffee_state: count.coffee_state, warehouse_id: count.warehouse_id, entered_at: count.counted_at,
                        net: count.net_weight, gross: [ count.gross_weight, 0 ].max, sacks: 0, damage: 0, purchase_value: 0, costs: 0))
          else
            take(count, count.coffee_state, count.warehouse_id, -count.net_weight)
          end
        } ]
      end
    end

    # { [shipment or process id, [source class, source id]] => net pounds }
    # of the lots of shipments (`column` :shipment_id) or of processes
    # (:coffee_conversion_id): each purchase of their invoices, and each
    # process they took a share of (Fernando, 2026-11-16).
    BATCH_OWNERS = %i[shipment_id coffee_conversion_id].freeze

    def batch_shares(column)
      raise ArgumentError, "unknown lot owner #{column}" unless BATCH_OWNERS.include?(column.to_sym)

      # An Arel column, never text: the owner never goes into the SQL as a string.
      owner = CoffeeBatch.arel_table[column.to_sym]
      purchases = CoffeeBatchInvoice.joins(:coffee_batch)
                                    .joins("JOIN purchases ON purchases.invoice_id = coffee_batch_invoices.invoice_id AND purchases.voided_at IS NULL")
                                    .where.not(coffee_batches: { column => nil })
                                    .group(owner, "purchases.id")
                                    .sum(Arel.sql("COALESCE(purchases.net_weight * #{CoffeeBatchInvoice::NET_SHARE_SQL}, 0)"))
                                    .to_h { |(owner_id, purchase_id), net| [ [ owner_id, [ "Purchase", purchase_id ] ], net.to_d.round(2) ] }
      conversions = CoffeeBatchConversion.joins(:coffee_batch).where.not(coffee_batches: { column => nil })
                                         .group(owner, "coffee_batch_conversions.coffee_conversion_id").sum(:net_weight)
                                         .to_h { |(owner_id, conversion_id), net| [ [ owner_id, [ "CoffeeConversion", conversion_id ] ], net.to_d.round(2) ] }
      purchases.merge(conversions)
    end

    # What a shipment or a process with lots takes: from each purchase or
    # process, its share; what is no longer there of one, from the oldest lots.
    def take_from_purchases(record, coffee_state, warehouse_id, shares)
      queue = @queues[[ coffee_state, warehouse_id ]]
      portions = []
      rest = 0.to_d
      shares.each do |(source_type, source_id), amount|
        wanted = amount.to_d
        queue.each do |lot|
          break unless wanted > EPSILON
          next unless lot.left? && lot.source.class.name == source_type && lot.source.id == source_id

          portion = lot.take(wanted)
          wanted -= portion.net
          portions << portion
        end
        rest += wanted
      end
      @portions[[ record.class.name, record.id ]] = portions
      return unless rest > EPSILON

      take(record, coffee_state, warehouse_id, rest)
      @portions[[ record.class.name, record.id ]] = portions + @portions[[ record.class.name, record.id ]]
    end

    # Keeps each warehouse's queue oldest first (a transferred part keeps its date).
    def add(lot)
      queue = @queues[[ lot.coffee_state, lot.warehouse_id ]]
      index = queue.bsearch_index { |other| other.entered_at > lot.entered_at } || queue.size
      queue.insert(index, lot)
    end

    def take(record, coffee_state, warehouse_id, amount)
      rest = amount.to_d
      portions = []
      @queues[[ coffee_state, warehouse_id ]].each do |lot|
        break unless rest > EPSILON
        next unless lot.left?

        portion = lot.take(rest)
        rest -= portion.net
        portions << portion
      end
      portions << Portion.new(lot: nil, net: rest, gross: 0, sacks: 0, damage: 0, purchase_value: 0, costs: 0) if rest > EPSILON
      @portions[[ record.class.name, record.id ]] = portions
    end
end
