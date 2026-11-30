module Sales
  # An advance applied to sales by a % of it or an amount (Fernando,
  # 2026-11-16 and 2026-11-30), chosen
  # like the invoices of a lot: from the advance (its sales with something
  # due, of any buyer: a bank's advance pays any sale) or from a sale (the
  # pending advances). All of them saved together or none. The main user
  # changes one's day and amount (edit/update, Fernando 2026-11-30).
  class BuyerAdvanceSalesController < ApplicationController
    before_action -> { authorize BuyerAdvanceSale, :create? }, only: %i[new create]
    before_action :set_side, only: %i[new create]

    def new
      if @advance
        sales = policy_scope(Sale).active.where.not(payment_status: "paid")
        # A buyer's advance pays its own sales; a bank's, anyone's (Fernando, 2026-11-29).
        sales = sales.where(buyer_id: @advance.buyer_id) unless @advance.buyer.bank?
        @filter = SaleFilter.new(params)
        @sales, @next_page = @filter.results(sales)
      else
        # The sale's buyer's advances and the banks' (Fernando, 2026-11-29).
        buyers = Buyer.where(kind: "bank").or(Buyer.where(id: @sale.buyer_id)).select(:id)
        @advances = policy_scope(BuyerAdvance).pending.where("#{BuyerAdvance::BALANCE_SQL} > 0").where(buyer_id: buyers)
                                              .includes(:buyer, :applications, :refunds).order(:received_on, :id).to_a
      end
    end

    def create
      chosen = params.fetch(:shares, {}).to_unsafe_h.select { |_, share| share[:chosen] == "1" }
      return redirect_back_to_side(alert: t(".none")) if chosen.empty?

      applied_on = parse_date(params[:applied_on]) || Time.zone.today
      BuyerAdvanceSale.transaction do
        chosen.each do |id, share|
          advance = @advance&.reload || policy_scope(BuyerAdvance).pending.find(id)
          sale = @sale&.reload || policy_scope(Sale).active.find(id)
          # By the field typed last: the % or the lempiras.
          by_amount = share[:by] == "amount"
          BuyerAdvanceSale.create!(buyer_advance: advance, sale:, applied_on:, created_by: Current.user,
                                   percent: (share[:percent] unless by_amount), requested_amount: (share[:amount] if by_amount))
        end
      end
      redirect_back_to_side(notice: t(".success", count: chosen.size))
    rescue ActiveRecord::RecordInvalid => error
      redirect_back_to_side(alert: t(".failed", errors: error.record.errors.full_messages.to_sentence), again: true)
    end

    def edit
      @application = authorize BuyerAdvanceSale.includes(:sale, buyer_advance: :buyer).find(params[:id])
    end

    def update
      @application = authorize BuyerAdvanceSale.includes(:sale, buyer_advance: :buyer).find(params[:id])
      revision = params.expect(buyer_advance_sale: [ :applied_on, :percent, :amount, :by ])
      by_amount = revision[:by] != "percent"
      @application.revise!(applied_on: parse_date(revision[:applied_on]), percent: (revision[:percent] unless by_amount),
                           amount: (revision[:amount] if by_amount))
      close_modal_with notice: t(".success"), fallback: back_from(@application)
    rescue ActiveRecord::RecordInvalid
      render :edit, status: :unprocessable_content
    end

    def destroy
      application = authorize BuyerAdvanceSale.find(params[:id])
      application.destroy!
      redirect_to back_from(application), notice: t(".success"), status: :see_other
    end

    private
      def back_from(application)
        params[:back] == "sale" ? sales_sale_path(application.sale) : sales_buyer_buyer_advance_path(application.buyer_advance.buyer, application.buyer_advance)
      end

      def set_side
        @advance = policy_scope(BuyerAdvance).find(params[:advance_id]) if params[:advance_id]
        @sale = policy_scope(Sale).find(params[:sale_id]) if params[:sale_id] && !@advance
        raise ActiveRecord::RecordNotFound unless @advance || @sale
      end

      def parse_date(value)
        Date.iso8601(value.to_s)
      rescue Date::Error
        nil
      end

      def redirect_back_to_side(again: false, **flash)
        path = if again then new_sales_advance_application_path(advance_id: @advance&.id, sale_id: @sale&.id)
        elsif @advance then sales_buyer_buyer_advance_path(@advance.buyer, @advance)
        else sales_sale_path(@sale)
        end
        redirect_to path, **flash
      end
  end
end
