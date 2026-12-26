# What everyone but user 1 sees while the system is paused (SystemPause,
# Fernando, 2026-12-26). Once it is open again, it takes them back in.
class SystemPausesController < ApplicationController
  allow_while_paused
  skip_after_action :verify_authorized
  layout "standalone"

  def show
    return redirect_to(root_path, status: :see_other) unless SystemPause.holds?(Current.user) || preview?

    @setting = ControlSetting.current
    @contract = CompletionContract.for_signer(Current.user)
  end

  private
    # User 1 looks at it from the Centro de control.
    def preview? = Current.user.data_exporter?
end
