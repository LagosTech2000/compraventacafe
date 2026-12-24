module Trading
  # Voiding a retention receipt: administrators only, with a reason.
  class RetentionReceiptVoidsController < ApplicationController
    before_action :set_receipt

    def new
    end

    def create
      @receipt.void!(Current.user, reason: params.dig(:retention_receipt, :void_reason))
      close_modal_with notice: t(".success", number: @receipt.display_number),
                       fallback: trading_producer_retention_receipt_path(@receipt.producer, @receipt)
    rescue ActiveRecord::RecordInvalid
      render :new, status: :unprocessable_content
    end

    private
      def set_receipt
        @receipt = authorize RetentionReceipt.where(producer_id: params[:producer_id]).find(params[:retention_receipt_id]), :void?
      end
  end
end
