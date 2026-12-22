module Sales
  # A shipment sold in parts (Fernando, 2026-12-19): its parts are weighed
  # and sold in «Repartir el camión» (ShipmentSplitsController). «Ya no
  # queda más» closes it; «Todavía queda café» opens it again.
  class ShipmentPartsController < ApplicationController
    before_action :set_shipment

    def finish
      authorize @shipment, :finish_parts?
      @shipment.finish_parts!
      redirect_to sales_shipment_path(@shipment, anchor: "shipment-parts"), notice: t(".success")
    end

    def reopen
      authorize @shipment, :reopen_parts?
      @shipment.reopen_parts!
      redirect_to sales_shipment_path(@shipment, anchor: "shipment-parts"), notice: t(".success")
    end

    private
      def set_shipment
        @shipment = Shipment.includes(:buyer, :shipment_return, parts: :buyer).find(params[:shipment_id])
      end
  end
end
