module Sales
  # «Repartir el camión» (Fernando, 2026-12-21): a shipment sold among
  # several buyers in one screen (ShipmentSplit). Each buyer with its scale
  # and price, sold at once, and what is left; all of it or nothing.
  class ShipmentSplitsController < ApplicationController
    before_action :set_shipment

    def edit
      @split = ShipmentSplit.new(shipment: @shipment, user: Current.user)
    end

    def update
      @split = ShipmentSplit.new(shipment: @shipment, user: Current.user, params: params.fetch(:split, ActionController::Parameters.new))
      if @split.save
        redirect_to sales_shipment_path(@shipment, anchor: "shipment-parts"), notice: t(".success", count: @split.sales.size)
      else
        render :edit, status: :unprocessable_content
      end
    end

    private
      def set_shipment
        @shipment = Shipment.includes(:buyer, :warehouse, :shipment_return, :active_sale_line, :sale, parts: [ :buyer, { active_sale_line: :sale } ]).find(params[:shipment_id])
        authorize @shipment, :split?
        authorize Sale, :create?
      end
  end
end
