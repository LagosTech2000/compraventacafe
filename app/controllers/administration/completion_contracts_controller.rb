module Administration
  # The completion contract from the Centro de control (Fernando,
  # 2026-12-24; only the main user): its text and who signs it, turning it
  # on and off, the payment, his signature, voiding it and the copy to send
  # by email. preview shows it as the client will see it; nothing is saved.
  class CompletionContractsController < ApplicationController
    before_action { authorize :maintenance, :create? }
    before_action :set_contract
    before_action :require_contract, except: %i[ show edit update download ]

    def show
      @setting = ControlSetting.current
      @voided = CompletionContract.voided.includes(:signer)
    end

    def edit
      @contract ||= CompletionContract.build_next
      return unless @contract.client_signed?

      redirect_to administration_completion_contract_path, alert: t("administration.completion_contracts.already_signed")
    end

    def update
      @contract ||= CompletionContract.new
      if @contract.update(params.expect(completion_contract: %i[title body amount payment_instructions signer_id lock_version]))
        redirect_to administration_completion_contract_path, notice: t(".success")
      else
        render :edit, status: :unprocessable_content
      end
    end

    def preview
      @preview = true
      # What each step looks like, signature included.
      @signing = params[:step] == "sign"
      @signed_preview = params[:step] == "signed"
      render "completion_contracts/show", layout: "standalone"
    end

    def activate = finish(@contract.client_signed? || @contract.update(active: true, activated_at: Time.current))
    def deactivate = finish(@contract.update(active: false))

    def payment
      finish @contract.record_payment!(contract_params(:paid_on, :payment_method, :payment_reference))
    end

    def sign
      form = contract_params(:developer_name, :developer_dni, :signature)
      finish @contract.sign_as_developer!(name: form[:developer_name], dni: form[:developer_dni], signature: form[:signature],
                                          ip: request.remote_ip, device: request.user_agent)
    end

    def void
      finish @contract.void!(contract_params(:void_reason)[:void_reason])
    end

    # The current one, or a voided one (?voided=id).
    def download
      contract = params[:voided] ? CompletionContract.voided.find(params[:voided]) : require_contract
      return if performed?

      send_data CompletionContractPdf.new(contract).render, filename: CompletionContractPdf.file_name(contract), type: "application/pdf"
    end

    private
      def set_contract
        @contract = CompletionContract.current
      end

      def require_contract
        @contract || redirect_to(administration_completion_contract_path, alert: t("administration.completion_contracts.none"))
      end

      def contract_params(*keys) = params.expect(completion_contract: keys)

      def finish(saved)
        if saved
          redirect_to administration_completion_contract_path, notice: t(".success"), status: :see_other
        else
          show
          render :show, status: :unprocessable_content
        end
      end
  end
end
