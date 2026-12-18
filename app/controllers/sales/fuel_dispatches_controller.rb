module Sales
  # «Combustible» (Fernando, 2026-11-22): the business's fuel and oil
  # dispatched to its vehicles, by day and by vehicle, and what is left.
  #
  # «Despachar combustible» (Fernando, 2026-12-18: «mejorar el proceso de
  # despacho de combustible para que sea más intuitivo»): its own form,
  # vehicle first, then how much of each supply of the business, the day
  # and, when that vehicle went for coffee that day, the purchase. It saves
  # the same «Uso del negocio» exit (SupplyExit) as «Salidas de insumos», so
  # every rule of a dispatch is the model's.
  class FuelDispatchesController < ApplicationController
    def show
      authorize [ :sales, :fuel_dispatch ]
      @filter = FuelDispatchFilter.new(params)
    end

    # From a purchase (it brings its vehicle and day), a vehicle or a day.
    def new
      purchase = Purchase.active.owned.where.not(vehicle_id: nil).find_by(id: params[:purchase_id])
      @exit = authorize SupplyExit.new(kind: "business_use", purchase:, vehicle_id: purchase&.vehicle_id || params[:vehicle_id],
                                       exited_on: purchase&.purchased_at&.to_date || requested_day || Time.zone.today)
    end

    def create
      @exit = authorize SupplyExit.new(dispatch_params.merge(kind: "business_use", created_by: Current.user))

      if @exit.save
        close_modal_with notice: t(".success", what: @exit.summary, vehicle: @exit.vehicle.plate), fallback: sales_fuel_dispatches_path
      else
        render :new, status: :unprocessable_content
      end
    end

    private
      # A dispatch from a daily close comes with its day.
      def requested_day
        day = Date.iso8601(params[:exited_on].to_s)
        day if day <= Time.zone.today
      rescue Date::Error
        nil
      end

      # One quantity per supply of the business: the ones left empty did not go.
      def dispatch_params
        sent = params.expect(supply_exit: [ :exited_on, :vehicle_id, :purchase_id, :observations, { lines_attributes: [ %i[supply_id quantity] ] } ])
        sent_lines = sent.delete(:lines_attributes)
        sent_lines = sent_lines.respond_to?(:values) ? sent_lines.values : Array(sent_lines)
        ids = Supply.of_the_business.ids.map(&:to_s)
        sent.merge(lines_attributes: sent_lines.select { it[:quantity].present? && ids.include?(it[:supply_id].to_s) }.map { it.to_h })
      end
  end
end
