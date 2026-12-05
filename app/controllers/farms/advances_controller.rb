module Farms
  # Advances to the workers of a farm's payroll (plan maestro 2.1), as in
  # the Planilla interna: given in a modal (from the «Anticipos» tab or
  # next to a worker), with a receipt to print; removed only while not
  # taken off a payment.
  class AdvancesController < ApplicationController
    include FarmsPayrollScoped

    def new
      member = @payroll.members.active.find_by(id: params[:member_id])
      @advance = authorize @payroll.advances.build(member:, given_on: Time.zone.today, payment_method: "cash",
                                                  money_account: MoneyAccount.default_for("cash"))
    end

    def create
      @advance = authorize @payroll.advances.build(advance_params.merge(created_by: Current.user))

      if @advance.save
        # The tab with it, and its receipt open in the modal to print.
        close_modal_with notice: t(".success"), fallback: farms_payroll_advance_path(@payroll, @advance),
                         visit: farms_payroll_path(@payroll, tab: "advances", receipt_advance: @advance.id)
      else
        render :new, status: :unprocessable_content
      end
    end

    # Its receipt: original and copy, each printed on its own sheet.
    def show
      @advance = authorize @payroll.advances.includes(:money_account, :created_by, :payment, member: [ :person, :role ]).find(params[:id])
    end

    def destroy
      advance = authorize @payroll.advances.find(params[:id])
      advance.destroy!
      close_modal_with notice: t(".success"), fallback: payroll_tab_path("advances")
    end

    private
      def advance_params
        params.expect(payroll_advance: [ :payroll_member_id, :given_on, :amount, :payment_method, :money_account_id, :observations ])
      end
  end
end
