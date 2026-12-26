# Documentos privados (Fernando, 2026-10-22): the promissory note (pagaré)
# and the private loan contract, two fixed documents nobody adds or
# removes; and the templates the admins create (Fernando, 2026-12-26), each
# with its name, printed for a loan or for a person (used_for), and turned
# off instead of deleted. Admins edit their text in Administración (with a
# rich text editor and variables). They print for a person from their credit account
# (PrivateDocumentPrint), filled with the person's data and, if chosen, one
# of their loans (PrivateDocumentVariables).
#
# Their text is the client's: it lives in the database only, never in the
# repository (it is public). `bin/rails private_documents:load` puts a
# local HTML file into one of them.
class PrivateDocument < ApplicationRecord
  include Auditable

  KEYS = %w[promissory_note loan_contract].freeze
  MAX_BODY = 500_000
  # What a template prints for.
  USES = %w[loan person].freeze
  TEMPLATE_KEY = /\Atemplate_\h{16}\z/

  belongs_to :updated_by, class_name: "User", optional: true
  has_many :prints, class_name: "PrivateDocumentPrint", dependent: :restrict_with_error

  normalizes :body, with: ->(html) { PrivateDocumentHtml.sanitize(html) }

  normalizes :title, with: ->(value) { value.squish.presence }

  before_validation(on: :create) { self.key ||= "template_#{SecureRandom.hex(8)}" }

  validates :key, uniqueness: true
  validates :key, format: { with: TEMPLATE_KEY }, unless: :fixed?
  validates :title, presence: true, length: { maximum: 80 }, uniqueness: { case_sensitive: false }, unless: :fixed?
  validates :used_for, inclusion: { in: USES }
  validate :fixed_stay_fixed, :use_stays_once_printed, :no_loan_data_for_a_person
  validates :body, length: { maximum: MAX_BODY }

  # The two rows, created when missing (a fresh database loads schema.rb
  # and skips the migrations). Idempotent.
  def self.ensure_all!
    return if where(key: KEYS).count == KEYS.size

    insert_all(KEYS.map { |key| { key:, body: "" } }, unique_by: :key)
  end

  # Both, in their fixed order.
  def self.ordered
    ensure_all!
    where(key: KEYS).includes(:updated_by).sort_by { |document| KEYS.index(document.key) }
  end

  # The ones the admins created, by name.
  scope :templates, -> { where.not(key: KEYS).order(:title) }
  # The ones offered to print for a loan or a person.
  scope :offered_for, ->(use) { templates.where(used_for: use, active: true).where.not(body: "") }

  def self.fetch(key)
    ensure_all!
    find_by!(key: key.to_s)
  end

  def to_param = key

  def fixed? = KEYS.include?(key)

  def name = fixed? ? I18n.t("private_documents.names.#{key}") : title.to_s

  def description = I18n.t(fixed? ? "private_documents.descriptions.#{key}" : "private_documents.uses.#{used_for}")

  # The groups of variables its editor offers.
  def variable_groups = used_for == "person" && persisted? ? PrivateDocumentVariables::GROUPS.except("loan") : PrivateDocumentVariables::GROUPS

  alias_method :audit_label, :name

  def blank_body? = PrivateDocumentHtml.blank?(body)

  def variable_keys = PrivateDocumentHtml.variable_keys(body)

  # Filled in for a person (and a loan of theirs, or none).
  def filled_body(person:, loan: nil)
    PrivateDocumentHtml.fill(body, PrivateDocumentVariables.new(person:, loan:))
  end

  private
    def fixed_stay_fixed
      errors.add(:base, :fixed) if fixed? && (title || used_for != "loan" || !active?)
    end

    def use_stays_once_printed
      errors.add(:used_for, :printed) if persisted? && used_for_changed? && prints.exists?
    end

    # There is no loan to fill them from.
    def no_loan_data_for_a_person
      return unless used_for == "person"

      loan_keys = variable_keys.select { it.start_with?("loan.") }
      errors.add(:body, :loan_variables, names: loan_keys.map { PrivateDocumentVariables.label(it) }.to_sentence) if loan_keys.any?
    end
end
