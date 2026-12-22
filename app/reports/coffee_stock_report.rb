# The coffee's kardex in a period (Comercialización): every purchase that
# came in (its net), every truck that left (its net on the local scale) and
# every conversion (what went into it, what came out of it),
# and every physical count's adjustment (StockCount, 2026-11-18),
# by coffee state, with the stock before, after and in between. Voided ones
# are left out, as in the stock. Purchases and shipments are put together
# in Ruby (InMemoryReport).
class CoffeeStockReport < Report
  include InMemoryReport

  # Of the whole business: a transfer between warehouses changes nothing here.
  KINDS = StockLedger::KINDS - %w[transfer_in transfer_out]

  Entry = Data.define(:id, :date, :at, :kind, :description, :coffee_state, :pounds_in, :pounds_out, :route) do
    def net = pounds_in - pounds_out
    def quintals = PurchaseCalculation.quintals(net)
  end

  self.module_key = "sales"
  def self.permission_keys = %w[sales.stock]
  self.date_column = "date"
  self.default_period = "this_month"
  self.default_sort = :at
  self.default_measure = :net

  filter :coffee_state, :choice, in: Purchase::COFFEE_STATES
  filter :kind, :choice, in: KINDS

  detail { |entry| entry.route && (entry.kind != "purchase" || policy(Purchase).show?) ? public_send(*entry.route) : nil }

  column(:at, :datetime, sort: :at)
  column(:kind, :text, sort: :kind) { |entry| I18n.t("reports.types.coffee_stock.kinds.#{entry.kind}") }
  column(:description, :text, sort: :description, &:description)
  column(:coffee_state, :text, sort: :coffee_state, priority: 2) { |entry| Purchase.human_attribute_name("coffee_state/#{entry.coffee_state}") }
  column(:pounds_in, :pounds, sort: :pounds_in) { |entry| entry.pounds_in if entry.pounds_in.positive? }
  column(:pounds_out, :pounds, sort: :pounds_out) { |entry| entry.pounds_out if entry.pounds_out.positive? }

  measure :count, :integer, nil
  measure :pounds_in, :pounds, nil
  measure :pounds_out, :pounds, nil
  measure :net, :pounds, nil

  group :day, unit: "day"
  group :week, unit: "week"
  group :month, unit: "month"
  group :coffee_state, translate: ->(state) { Purchase.human_attribute_name("coffee_state/#{state}") }
  group :kind, translate: ->(kind) { I18n.t("reports.types.coffee_stock.kinds.#{kind}") }

  kpi(:pounds_in, :pounds, good: :up) { |entries, _| entries.sum(0.to_d, &:pounds_in) }
  kpi(:pounds_out, :pounds, good: :up) { |entries, _| entries.sum(0.to_d, &:pounds_out) }
  kpi(:net, :pounds) { |entries, _| entries.sum(0.to_d, &:net) }
  # What there was before and after the period (end of its last day).
  kpi(:opening, :pounds, compare: false) { |_, in_period| stock_at(in_period.range&.begin&.yesterday) }
  kpi(:closing, :pounds, compare: false) { |_, in_period| stock_at(in_period.range&.end || today) }

  def apply_filters(entries)
    entries = entries.select { |entry| entry.coffee_state == filter.coffee_state } if filter.coffee_state
    entries = entries.select { |entry| entry.kind == filter.kind } if filter.kind
    entries
  end

  def charts
    entries = records
    unit = bucket_unit
    dates = buckets(unit, entries.map { |entry| bucket(entry.date, unit) }.uniq)
    by_bucket = entries.group_by { |entry| bucket(entry.date, unit) }
    ins = dates.map { |date| number(by_bucket.fetch(date, []).sum(0, &:pounds_in)) }
    outs = dates.map { |date| number(by_bucket.fetch(date, []).sum(0, &:pounds_out)) }
    running = stock_at(dates.first&.yesterday).to_d
    balance = ins.zip(outs).map { |pounds_in, pounds_out| number(running += pounds_in - pounds_out) }
    stock = CoffeeStock.new(period.range&.end || today).rows.select { |row| filter.coffee_state.nil? || row.coffee_state == filter.coffee_state }

    [
      chart(:flow, :combo, labels: dates.map { |date| bucket_label(date, unit) },
                           datasets: [ dataset(:pounds_in, ins, format: :pounds), dataset(:pounds_out, outs, format: :pounds),
                                       dataset(:stock, balance, format: :pounds, kind: :line, axis: :y2) ], wide: true,
                           tones: { I18n.t("reports.types.coffee_stock.series.pounds_in") => "success",
                                    I18n.t("reports.types.coffee_stock.series.pounds_out") => "danger" }),
      chart(:by_state, :doughnut, labels: stock.map(&:human_coffee_state), datasets: [ dataset(:stock, stock.map { number([ it.stock, 0 ].max) }, format: :pounds) ])
    ]
  end

  private
    # Net pounds in stock at the end of a day (of the chosen coffee state).
    def stock_at(date)
      return 0.to_d unless date

      CoffeeStock.new(date).rows.select { |row| filter.coffee_state.nil? || row.coffee_state == filter.coffee_state }.sum(&:stock)
    end

    def load(in_period)
      purchases(in_period) + shipments(in_period) + conversions(in_period) + counts(in_period) + returns(in_period)
    end

    # What came back of a shipment sold in parts (Fernando, 2026-12-19).
    def returns(in_period)
      within(ShipmentReturn.joins(:warehouse, :shipment).merge(Shipment.active), in_period, column: "shipment_returns.returned_at", type: :datetime)
        .pluck("shipments.id", "shipments.number", "shipment_returns.id", "shipment_returns.returned_at", "shipments.coffee_state", "shipment_returns.net_weight", "warehouses.name")
        .map do |shipment_id, number, id, at, state, net, warehouse|
          Entry.new(id: "shipment_return-#{id}", date: at.in_time_zone.to_date, at:, kind: "shipment_return",
                    description: I18n.t("reports.types.coffee_stock.shipment_return", number: format("%04d", number), warehouse:),
                    coffee_state: state, pounds_in: net.to_d, pounds_out: 0.to_d, route: [ :sales_shipment_path, shipment_id ])
        end
    end

    # A count's adjustment: in when it found more, out when less.
    def counts(in_period)
      within(StockCount.active.where.not(net_weight: 0).joins(:warehouse), in_period, column: "stock_counts.counted_at", type: :datetime)
        .pluck("stock_counts.id", "stock_counts.number", "stock_counts.counted_at", "stock_counts.coffee_state", "stock_counts.net_weight", "warehouses.name")
        .map do |id, number, at, state, net, warehouse|
          Entry.new(id: "adjustment-#{id}", date: at.in_time_zone.to_date, at:, kind: "adjustment",
                    description: I18n.t("reports.types.coffee_stock.adjustment", number: format("%04d", number), warehouse:),
                    coffee_state: state, pounds_in: [ net.to_d, 0 ].max, pounds_out: [ -net.to_d, 0 ].max, route: [ :sales_stock_count_path, id ])
        end
    end

    # A conversion moves coffee twice: out of its state when weighed, into
    # the new one when its result is entered.
    def conversions(in_period)
      out = within(CoffeeConversion.active, in_period, column: "coffee_conversions.weighed_at", type: :datetime)
              .pluck(:id, :number, :weighed_at, :from_state, :to_state, :input_net_weight)
              .map { |id, number, at, from, to, net| conversion_entry("conversion_out", id, number, at, from, to, from, pounds_out: net) }
      came = within(CoffeeConversion.active.where.not(finished_at: nil), in_period, column: "coffee_conversions.finished_at", type: :datetime)
               .pluck(:id, :number, :finished_at, :from_state, :to_state, :output_net_weight)
               .map { |id, number, at, from, to, net| conversion_entry("conversion_in", id, number, at, from, to, to, pounds_in: net) }
      out + came
    end

    def conversion_entry(kind, id, number, at, from, to, state, pounds_in: 0, pounds_out: 0)
      Entry.new(id: "#{kind}-#{id}", date: at.in_time_zone.to_date, at:, kind:,
                description: I18n.t("reports.types.coffee_stock.#{kind}", number: format("%04d", number),
                                    from: CoffeeConversion.human_state(from), to: CoffeeConversion.human_state(to)),
                coffee_state: state, pounds_in: pounds_in.to_d, pounds_out: pounds_out.to_d, route: [ :sales_coffee_conversion_path, id ])
    end

    def purchases(in_period)
      within(Purchase.active.joins(producer: :person), in_period, column: "purchases.purchased_at", type: :datetime)
        .pluck("purchases.id", "purchases.purchased_at", "purchases.coffee_state", "purchases.net_weight",
               Arel.sql("people.first_names || ' ' || people.last_names"))
        .map do |id, at, state, net, name|
          Entry.new(id: "purchase-#{id}", date: at.in_time_zone.to_date, at:, kind: "purchase", description: I18n.t("reports.types.coffee_stock.purchase", number: id, name:),
                    coffee_state: state, pounds_in: net.to_d, pounds_out: 0.to_d, route: [ :trading_purchase_path, id ])
        end
    end

    def shipments(in_period)
      within(Shipment.active.joins(:buyer), in_period, column: "shipments.departed_at", type: :datetime)
        .pluck("shipments.id", "shipments.number", "shipments.departed_at", "shipments.coffee_state", Arel.sql(Shipment::STOCK_NET_SQL), "buyers.name")
        .map do |id, number, at, state, net, name|
          Entry.new(id: "shipment-#{id}", date: at.in_time_zone.to_date, at:, kind: "shipment",
                    description: I18n.t("reports.types.coffee_stock.shipment", number: format("%04d", number), name:),
                    coffee_state: state, pounds_in: 0.to_d, pounds_out: net.to_d, route: [ :sales_shipment_path, id ])
        end
    end
end
