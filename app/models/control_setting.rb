# What the control center sets globally (Fernando, 2026-11-15): the hourly
# rate the developments quoted apart are valued with, and the Asistente de
# IA's master switch, monthly cap and counter reset (Fernando, 2026-12-03).
# One row.
class ControlSetting < ApplicationRecord
  include Auditable

  validates :hourly_rate, numericality: { greater_than: 0, less_than: 10**7 }
  # The Asistente de IA's monthly cap, in US dollars (Fernando, 2026-12-03).
  validates :assistant_monthly_cap, numericality: { greater_than: 0, less_than: 10_000 }

  validates :pause_message, length: { maximum: 250 }
  validate { errors.add(:first_used_on, :in_the_future) if first_used_on&.future? }

  normalizes :pause_message, with: ->(value) { value.strip.presence }

  after_commit(if: :saved_change_to_paused_at?) { SystemPause.refresh_screens }

  def self.current = first || create!(hourly_rate: 100)

  def audit_label = I18n.t("administration.control_centers.show.settings")
end
