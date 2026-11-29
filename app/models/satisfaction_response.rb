# The answer to the satisfaction survey (Fernando, 2026-11-29): whether the
# client is satisfied with the system and whether they feel it complete;
# if not, what is missing, each thing apart (SatisfactionResponseItem), as
# specific as they can. It never speaks of dates or deadlines.
#
# Shown on entering, from STARTS_ON, to administrators (never the main
# user), until someone answers (then to nobody); «Responder después» leaves
# it until the next day. The main user sees it as a test from the Centro de
# control (nothing is saved).
class SatisfactionResponse < ApplicationRecord
  include Auditable

  STARTS_ON = Date.new(2026, 12, 7)

  belongs_to :user
  has_many :items, -> { order(:id) }, class_name: "SatisfactionResponseItem", dependent: :destroy, inverse_of: :satisfaction_response
  accepts_nested_attributes_for :items, reject_if: ->(attributes) { attributes["description"].blank? }

  validates :satisfied, :complete, inclusion: { in: [ true, false ] }
  validates :comments, length: { maximum: 2_000 }
  validate { errors.add(:items, :blank) if complete == false && items.reject(&:marked_for_destruction?).empty? }

  def self.answered? = exists?

  # Whether the survey shows to this user now.
  def self.due_for?(user, today: Time.zone.today)
    return false unless user&.active? && user.admin? && !user.data_exporter?
    return false if today < STARTS_ON || answered?

    user.survey_postponed_on.nil? || user.survey_postponed_on < today
  end

  def audit_label = I18n.t("satisfaction_surveys.audit_label", name: user&.name)
end
