module Sales
  # The suppliers that give supplies on credit (client, 2026-12-18), with
  # the interest they usually charge.
  class CreditSuppliersController < ApplicationController
    before_action :set_credit_supplier, only: %i[ edit update ]

    def index
      authorize CreditSupplier
      @filter = CreditSupplierFilter.new(params)
      @credit_suppliers, @next_page = @filter.results(policy_scope(CreditSupplier))
    end

    def new
      @credit_supplier = authorize CreditSupplier.new
    end

    def create
      @credit_supplier = authorize CreditSupplier.new(credit_supplier_params)

      if @credit_supplier.save
        close_modal_with notice: t(".success"), fallback: sales_credit_suppliers_path
      else
        render :new, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @credit_supplier.update(credit_supplier_params)
        close_modal_with notice: t(".success"), fallback: sales_credit_suppliers_path
      else
        render :edit, status: :unprocessable_content
      end
    end

    private
      def set_credit_supplier
        @credit_supplier = authorize CreditSupplier.find(params[:id])
      end

      def credit_supplier_params
        params.expect(credit_supplier: [ :name, :credit_interest, :interest_rate, :active ])
      end
  end
end
