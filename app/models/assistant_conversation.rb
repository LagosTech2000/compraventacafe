# One open conversation per user with the Asistente de IA (Assistant). Its
# text lives only while it is open (Fernando, 2026-12-02): ending it, signing
# out or 24 hours without messages deletes it. Not audited on purpose: the
# audit would keep the text.
class AssistantConversation < ApplicationRecord
  IDLE_LIMIT = 24.hours

  belongs_to :user
  has_many :messages, -> { order(:id) }, class_name: "AssistantMessage", dependent: :delete_all, inverse_of: :conversation

  validates :model_key, inclusion: { in: Assistant::MODELS.keys }

  before_validation { self.last_message_at ||= Time.current }

  scope :stale, -> { where(last_message_at: ...IDLE_LIMIT.ago) }

  # Drops the conversations left without messages for 24 hours.
  def self.forget_stale! = stale.destroy_all

  def self.current_for(user)
    forget_stale!
    find_or_create_by!(user:)
  end

  def model = Assistant.model(model_key)
  def sonnet? = model_key == "sonnet"

  # Still writing an answer: a new question waits.
  def busy? = messages.where(status: AssistantMessage::OPEN_STATUSES).exists?

  def transcript
    messages.map { "#{it.human_role}: #{it.content}" }.join("\n\n")
  end
end
