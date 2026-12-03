# «Enviar reporte al desarrollador» from the Asistente de IA (Fernando,
# 2026-12-02): a possible problem, written up by the AI for the user (a
# short summary) and for the developer (details), with the whole
# conversation — the one place where its text is kept. Listed in the
# Centro de control (only User::DATA_EXPORTER_ID), new or resolved.
class AssistantReport < ApplicationRecord
  include Auditable

  STATUSES = %w[writing new resolved].freeze
  DETAIL_KEYS = %w[attempted expected happened steps].freeze

  belongs_to :user

  validates :status, inclusion: { in: STATUSES }
  validates :note, length: { maximum: AssistantMessage::MAX_QUESTION }
  validate :has_something_to_report, on: :create

  before_save { self.resolved_at = (status == "resolved" ? (resolved_at || Time.current) : nil) }

  scope :newest_first, -> { order(created_at: :desc) }

  def human_status = I18n.t("assistant_reports.statuses.#{status}")
  def audit_label = I18n.t("assistant_reports.audit_label", id:, name: user&.name)

  def detail(key) = details[key.to_s].presence

  private
    def has_something_to_report
      errors.add(:note, :blank) if note.blank? && transcript.blank?
    end
end
