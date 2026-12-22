module Sales
  # What was not sold of a shipment sold in parts goes back to a warehouse
  # (Fernando, 2026-12-19): weighed on the local scale, it comes into stock
  # and the shipment has nothing more to sell. Removed while its day is open
  # and nothing took that coffee afterwards.
  class ShipmentReturnsController < ApplicationController
    before_action :set_shipment

    def new
      authorize @shipment, :sell_parts?
      @return = @shipment.build_shipment_return(returned_at: Time.current.change(sec: 0), warehouse: @shipment.warehouse,
                                                humidity_percent: @shipment.origin_humidity_percent, damage_percent: @shipment.origin_damage_percent,
                                                yield_factor: @shipment.origin_yield_factor)
    end

    def create
      authorize @shipment, :sell_parts?
      @return = @shipment.build_shipment_return(return_params.merge(created_by: Current.user))
      if Shipment.transaction { @return.save || raise(ActiveRecord::Rollback) }
        close_modal_with notice: t(".success", pounds: helpers.format_pounds(@return.net_weight)), fallback: sales_shipment_path(@shipment)
      else
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      authorize @shipment, :remove_return?
      @shipment.shipment_return.remove!
      redirect_to sales_shipment_path(@shipment, anchor: "shipment-parts"), notice: t(".success"), status: :see_other
    rescue ActiveRecord::RecordInvalid => error
      redirect_to sales_shipment_path(@shipment, anchor: "shipment-parts"), alert: error.record.errors.full_messages.to_sentence, status: :see_other
    end

    private
      def set_shipment
        @shipment = Shipment.includes(:buyer, :warehouse, :shipment_return, :parts).find(params[:shipment_id])
      end

      def return_params
        params.expect(shipment_return: [ :warehouse_id, :returned_at, :gross_weight, :sacks, :humidity_percent, :damage_percent, :yield_factor ])
      end
  end
end
