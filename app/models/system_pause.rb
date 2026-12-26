# The system paused (Fernando, 2026-12-26): nobody but user 1 can use it;
# the others see a kind page asking to contact the developer
# (SystemPausesController, Authentication#require_open_system). Nothing is
# lost or changed meanwhile. Two ways in:
#
# - The switch of the Centro de control (ControlSetting#paused_at).
# - The completion contract on, until the client signs it: its signer gets
#   the contract, everyone else this page.
module SystemPause
  STREAM = "system_pause".freeze

  module_function

  def on? = switched_on? || CompletionContract.waiting.exists?

  def switched_on? = ControlSetting.where.not(paused_at: nil).exists?

  def holds?(user) = !user.data_exporter? && on?

  # Every open page asks the server again: paused, or back to work.
  def refresh_screens = Turbo::StreamsChannel.broadcast_refresh_to(STREAM)
end
