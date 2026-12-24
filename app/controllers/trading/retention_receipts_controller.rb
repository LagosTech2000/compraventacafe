module Trading
  # The end-of-season retention receipt of a producer: made from the
  # producer's page in a modal, printed in original and copy.
  class RetentionReceiptsController < ApplicationController
    before_action :set_producer

    def new
      @receipt = authorize @producer.retention_receipts.build(issued_on: Time.zone.today)
      set_seasons
      @receipt.season_year = @seasons.keys.first
      @receipt.farm = @producer.farms.first if @producer.farms.one?
    end

    def show
      @receipt = authorize @producer.retention_receipts.find(params[:id])
    end

    # The producer is locked meanwhile: two at once cannot take the same season.
    def create
      @receipt = authorize @producer.retention_receipts.build(receipt_params.merge(created_by: Current.user))

      if Producer.transaction { @producer.lock! && @receipt.save }
        path = trading_producer_retention_receipt_path(@producer, @receipt)
        close_modal_with notice: t(".success", number: @receipt.display_number), fallback: path, visit: path
      else
        set_seasons
        render :new, status: :unprocessable_content
      end
    end

    private
      def set_producer
        @producer = Producer.includes(:person).find(params[:producer_id])
      end

      def set_seasons
        @seasons = RetentionReceipt.pending_seasons(@producer)
      end

      def receipt_params
        params.expect(retention_receipt: %i[season_year farm_id price_per_quintal issued_on])
      end
  end
end
