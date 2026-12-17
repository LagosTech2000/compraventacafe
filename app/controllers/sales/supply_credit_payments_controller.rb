module Sales
  # Payments to the supplier of an entry of supplies on credit (Fernando,
  # 2026-12-17): each registers its investment in Control financiero; only
  # the last one is removed, and its investment goes with it.
  class SupplyCreditPaymentsController < ApplicationController
    before_action :set_entry

    def new
      balance = @entry.credit_balance
      @payment = authorize @entry.credit_payments.build(paid_on: Time.zone.today, amount: balance.total_owed, payment_method: "cash",
                                                        money_account_id: MoneyAccount.default_for("cash")&.id)
    end

    def create
      @payment = authorize @entry.credit_payments.build(payment_params.merge(created_by: Current.user))

      if @payment.save
        close_modal_with notice: t(".success", amount: helpers.format_money(@payment.amount)), fallback: sales_supply_entry_path(@entry)
      else
        render :new, status: :unprocessable_content
      end
    end

    def destroy
      payment = authorize @entry.credit_payments.find(params[:id])
      return redirect_to sales_supply_entry_path(@entry), alert: t(".not_last") unless payment.latest?

      if payment.destroy
        redirect_to sales_supply_entry_path(@entry), notice: t(".success")
      else
        redirect_to sales_supply_entry_path(@entry), alert: payment.errors.full_messages.to_sentence
      end
    end

    private
      def set_entry
        @entry = policy_scope(SupplyEntry).find(params[:supply_entry_id])
        authorize @entry, :show?
      end

      def payment_params
        params.expect(supply_credit_payment: %i[ paid_on amount payment_method money_account_id receipt_upload observations ])
      end
  end
end
