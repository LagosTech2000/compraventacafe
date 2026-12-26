# The completion contract, for whoever signs it for the client (Fernando,
# 2026-12-24): they read it, write their name and DNI (update) and sign
# with their finger (sign). It covers the whole screen, with no way to the
# rest of the system until they sign (Authentication#require_open_system).
# Afterwards it shows which step it is on, with their copy.
class CompletionContractsController < ApplicationController
  allow_while_paused
  before_action :set_contract
  layout "standalone"

  def show
    @signing = params[:step] == "sign" && @contract.accepted?
  end

  def update
    form = contract_params(:client_name, :client_dni, :text_digest)
    if @contract.accept!(name: form[:client_name], dni: form[:client_dni], seen: form[:text_digest])
      redirect_to completion_contract_path(step: "sign"), status: :see_other
    else
      render :show, status: :unprocessable_content
    end
  end

  def sign
    form = contract_params(:signature, :text_digest)
    if @contract.sign_as_client!(signature: form[:signature], seen: form[:text_digest], ip: request.remote_ip, device: request.user_agent)
      redirect_to completion_contract_path, notice: t(".success"), status: :see_other
    else
      @signing = @contract.accepted?
      render :show, status: :unprocessable_content
    end
  end

  def download
    send_data CompletionContractPdf.new(@contract).render, filename: CompletionContractPdf.file_name(@contract), type: "application/pdf"
  end

  private
    # Turned off (or never on): back to the system, which is open again.
    def set_contract
      @contract = CompletionContract.for_signer(Current.user)
      if @contract
        authorize @contract
      else
        skip_authorization
        redirect_to root_path, status: :see_other
      end
    end

    def contract_params(*keys) = params.expect(completion_contract: keys)
end
