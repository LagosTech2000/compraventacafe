# One thing the client says is missing (Fernando, 2026-11-29): what kind,
# in which module, how urgent and what exactly.
class SatisfactionResponseItem < ApplicationRecord
  include Auditable

  KINDS = %w[feature validation tool report other].freeze
  URGENCIES = %w[high medium low].freeze
  MODULES = (AppModule::KEYS + %w[general]).freeze

  belongs_to :satisfaction_response, inverse_of: :items

  normalizes :description, with: ->(value) { value.squish.presence }

  validates :kind, inclusion: { in: KINDS }
  validates :urgency, inclusion: { in: URGENCIES }
  validates :module_key, inclusion: { in: MODULES }
  validates :description, presence: true, length: { minimum: 15, maximum: 1_000 }

  def human_kind = self.class.human_attribute_name("kind/#{kind}")
  def human_urgency = self.class.human_attribute_name("urgency/#{urgency}")
  def human_module = module_key == "general" ? self.class.human_attribute_name("module_key/general") : AppModule.human_name(module_key)
  def audit_label = "#{human_kind} · #{human_module}"
end
