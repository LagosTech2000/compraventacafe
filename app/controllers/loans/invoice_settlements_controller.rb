module Loans
  # «Abonar con facturas» (client, 2026-12-21): pays a loan with the money
  # of the producer's invoices still to pay, by purchase, an amount or a %
  # of it (LoanInvoiceSettlement). From the loan it lists every pending
  # invoice of the person; from an invoice (invoice_id), only that one.
  class InvoiceSettlementsController < ApplicationController
    before_action :set_loan

    def new
      # The date can be changed on the form: it reloads with the debt on that date.
      @settlement = authorize LoanInvoiceSettlement.new(loan: @loan, user: Current.user, paid_on: params[:paid_on], invoice: @invoice)
    end

    def create
      @settlement = authorize LoanInvoiceSettlement.new(loan: @loan, user: Current.user, invoice: @invoice, **settlement_params)

      if @settlement.save
        redirect_to(@invoice ? trading_invoice_path(@invoice) : loans_loan_path(@loan),
                    notice: t(".success", count: @settlement.payments.size, amount: helpers.format_money(@settlement.total)))
      else
        render :new, status: :unprocessable_content
      end
    end

    private
      def set_loan
        @loan = Loan.owned.find(params[:loan_id])
        @invoice = Invoice.active.find(params[:invoice_id]) if params[:invoice_id].present?
      end

      def settlement_params
        permitted = params.expect(loan_invoice_settlement: [ :paid_on, :observations, shares: {} ])
        shares = permitted[:shares].to_h.transform_values { it.slice(:chosen, :by, :percent, :amount) }
        { paid_on: permitted[:paid_on], observations: permitted[:observations], shares: }
      end
  end
end
