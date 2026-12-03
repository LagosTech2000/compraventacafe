# What each call of the Asistente de IA cost (tokens and dollars), kept
# after the conversation is deleted. No text (Fernando, 2026-12-02).
class AssistantUsage < ApplicationRecord
  PURPOSES = %w[answer report test].freeze

  belongs_to :user

  validates :purpose, inclusion: { in: PURPOSES }

  # One record from the API's usage of a call.
  def self.record!(user:, model:, purpose:, usage:)
    read = usage.cache_read_input_tokens.to_i
    written = usage.cache_creation_input_tokens.to_i
    cost = (usage.input_tokens.to_i * model.input + usage.output_tokens.to_i * model.output +
            read * model.cache_read + written * model.cache_write) / 1_000_000
    create!(user:, model_id: model.id, purpose:, input_tokens: usage.input_tokens.to_i, output_tokens: usage.output_tokens.to_i,
            cache_read_tokens: read, cache_write_tokens: written, cost:)
  end

  # What the cap counts (Assistant.spend_range), by model and by user.
  def self.month_by_model = where(created_at: Assistant.spend_range).group(:model_id).sum(:cost)
  def self.month_by_user = where(created_at: Assistant.spend_range).joins(:user).group("users.name").sum(:cost)
end
