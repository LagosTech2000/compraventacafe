# A question or an answer of an AssistantConversation; deleted with it.
class AssistantMessage < ApplicationRecord
  ROLES = %w[user assistant].freeze
  STATUSES = %w[pending streaming done failed].freeze
  OPEN_STATUSES = %w[pending streaming].freeze

  # A question past this is cut: it is a help chat.
  MAX_QUESTION = 2_000

  belongs_to :conversation, class_name: "AssistantConversation", foreign_key: :assistant_conversation_id, inverse_of: :messages

  validates :role, inclusion: { in: ROLES }
  validates :status, inclusion: { in: STATUSES }
  validates :content, presence: true, length: { maximum: MAX_QUESTION }, if: :user?

  def user? = role == "user"
  def assistant? = role == "assistant"
  def open? = OPEN_STATUSES.include?(status)

  def human_role = I18n.t("assistant.roles.#{role}")
end
