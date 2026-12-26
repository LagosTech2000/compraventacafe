# The project's completion contract (Fernando, 2026-12-24), in three steps:
# 1. the client reads it and signs, 2. they pay and he records it, 3. he
# signs. Its text, names, DNI and amount are written in the system and live
# only in the database: never in the repository (public), and only user 1
# and the signer read them (the audit log says what happened, not what it says).
#
# While it is on (active), its signer cannot use anything else until they
# sign (holds?, Authentication#require_open_system). Turning it off
# loses nothing: it goes on from the same step.
#
# What the client signed can never change; each signature seals everything
# before it (client_seal, final_seal), so a change behind the system's back
# shows (intact?). Before the developer signs it can be voided, with a
# reason; the voided one stays and another starts from its text.
class CompletionContract < ApplicationRecord
  include Auditable

  PAYMENT_METHODS = %w[cash transfer].freeze
  TEXT = %w[title body amount payment_instructions signer_id].freeze
  ACCEPTANCE = %w[client_name client_dni accepted_at].freeze
  CLIENT_PART = (TEXT + ACCEPTANCE + %w[client_signed_at client_signature client_ip client_device]).freeze
  PAYMENT = %w[paid_on payment_method payment_reference].freeze
  DEVELOPER_PART = (PAYMENT + %w[developer_name developer_dni developer_signed_at developer_signature developer_ip developer_device]).freeze

  self.audit_skipped_attributes = CLIENT_PART - %w[signer_id accepted_at client_signed_at] + DEVELOPER_PART - %w[paid_on developer_signed_at] +
                                  %w[client_seal final_seal void_reason]

  belongs_to :signer, class_name: "User"

  normalizes :title, :client_name, :developer_name, :payment_reference, :void_reason, with: ->(value) { value.squish.presence }
  normalizes :client_dni, :developer_dni, with: FieldFormats::DIGITS
  normalizes :payment_instructions, with: ->(value) { CompletionContractHtml.printable(value).strip.presence }
  normalizes :body, with: ->(html) { CompletionContractHtml.sanitize(html) }

  validates :title, presence: true, length: { maximum: 150 }
  validates :body, length: { maximum: 200_000 }
  validates :amount, numericality: { greater_than_or_equal_to: 0, less_than: 10**9 }
  validates :payment_instructions, length: { maximum: 1_000 }
  validate :body_has_text, :everything_prints, :signer_can_sign, if: :text_changed_now?
  validate :signed_parts_stay, if: :persisted?

  with_options on: %i[accept client_sign] do
    validates :client_name, presence: true, field_format: :person_name, length: { maximum: 100 }
    validates :client_dni, presence: true, field_format: :dni
  end
  with_options on: :payment do
    validates :paid_on, presence: true
    validates :payment_method, inclusion: { in: PAYMENT_METHODS }
    validates :payment_reference, length: { maximum: 100 }
    validate { errors.add(:paid_on, :in_the_future) if paid_on&.future? }
  end
  with_options on: :developer_sign do
    validates :developer_name, presence: true, field_format: :person_name, length: { maximum: 100 }
    validates :developer_dni, presence: true, field_format: :dni
  end
  validates :void_reason, presence: true, length: { in: 5..300 }, on: :void

  # The signer read another text: they read again.
  before_update(if: :text_changed_now?) { ACCEPTANCE.each { self[it] = nil } unless client_signed? }
  before_destroy { throw :abort if client_signed? }
  after_commit :refresh_screens, if: -> { active? || client_signed? || saved_change_to_active? }

  scope :kept, -> { where(voided_at: nil) }
  # On, and the client has not signed: the system waits for it (SystemPause).
  scope :waiting, -> { kept.where(active: true, client_signed_at: nil) }
  scope :voided, -> { where.not(voided_at: nil).order(voided_at: :desc) }

  def self.current = kept.first

  # Whether the contract keeps this user from everything else.
  def self.holds?(user) = !user.data_exporter? && waiting.exists?(signer_id: user.id)

  # What the signer may open: on, or already signed by them.
  def self.for_signer(user) = kept.where(signer_id: user.id).where("active OR client_signed_at IS NOT NULL").first

  # A new one, from the text of the last one voided.
  def self.build_next
    new(voided.first&.attributes&.slice(*TEXT) || {})
  end

  def self.signers = User.active_admins.where.not(id: User::DATA_EXPORTER_ID).order(:name)

  def audit_label = self.class.model_name.human

  def accepted? = accepted_at.present?
  def client_signed? = client_signed_at_in_database.present?
  def paid? = paid_on_in_database.present?
  def completed? = developer_signed_at_in_database.present?
  def voided? = voided_at_in_database.present?

  # The step it is on (1 to 3), or 4 when done.
  def step
    return 4 if completed?
    return 3 if paid?

    client_signed? ? 2 : 1
  end

  # Which text a form was opened with (accept!, sign_as_client!).
  def text_digest = digest(TEXT)

  def accept!(name:, dni:, seen:)
    change(:accept) do
      next errors.add(:base, :text_changed) if seen != text_digest
      next errors.add(:base, :not_open) unless active? && !client_signed?

      assign_attributes(client_name: name, client_dni: dni, accepted_at: Time.current.floor)
    end
  end

  def sign_as_client!(signature:, seen:, ip:, device:)
    change(:client_sign) do
      next errors.add(:base, :text_changed) if seen != text_digest || !accepted?
      next errors.add(:base, :not_open) unless active? && !client_signed?
      next errors.add(:base, :signature_missing) unless (strokes = DrawnSignature.parse(signature))

      assign_attributes(client_signature: strokes, client_signed_at: Time.current.floor, client_ip: ip, client_device: device.to_s.first(250))
      self.client_seal = digest(CLIENT_PART)
    end
  end

  # Can be corrected until the developer signs.
  def record_payment!(attributes)
    change(:payment) do
      next errors.add(:base, :not_signed_yet) unless client_signed? && !completed?

      assign_attributes(attributes)
    end
  end

  def sign_as_developer!(name:, dni:, signature:, ip:, device:)
    change(:developer_sign) do
      next errors.add(:base, :not_paid_yet) unless paid? && !completed?
      next errors.add(:base, :tampered) unless intact?
      next errors.add(:base, :signature_missing) unless (strokes = DrawnSignature.parse(signature))

      assign_attributes(developer_name: name, developer_dni: dni, developer_signature: strokes, developer_signed_at: Time.current.floor,
                        developer_ip: ip, developer_device: device.to_s.first(250))
      self.final_seal = digest(DEVELOPER_PART, client_seal)
    end
  end

  def void!(reason)
    change(:void) do
      next errors.add(:base, :not_voidable) unless client_signed? && !completed?

      assign_attributes(void_reason: reason, voided_at: Time.current, active: false)
    end
  end

  # What was signed is still what the seals say.
  def intact?
    return true unless client_signed?

    client_seal == digest(CLIENT_PART) && (!completed? || final_seal == digest(DEVELOPER_PART, client_seal))
  end

  private
    # Runs on the latest version, one at a time; false, with errors, when it cannot.
    def change(context)
      with_lock do
        errors.clear
        yield
        errors.none? && save(context:)
      end
    end

    def text_changed_now? = new_record? || (changed & TEXT).any?

    def body_has_text
      errors.add(:body, :blank) if CompletionContractHtml.blank?(body)
    end

    def everything_prints
      { title:, body: CompletionContractHtml.text(body), payment_instructions: }.each do |attribute, text|
        characters = CompletionContractHtml.unprintable(text)
        errors.add(attribute, :unprintable, characters: characters.first(10).join(" ")) if characters.any?
      end
    end

    def signer_can_sign
      return unless signer

      errors.add(:signer, :cannot_sign) unless signer.active? && signer.admin? && !signer.data_exporter?
    end

    def signed_parts_stay
      touched = changed
      frozen = voided? || completed? ? touched - %w[active updated_at lock_version] : (client_signed? ? touched & (CLIENT_PART + %w[client_seal]) : [])
      errors.add(:base, :signed) if frozen.any?
    end

    def digest(fields, previous = nil)
      values = fields.map do |field|
        value = self[field]
        case value
        when BigDecimal then value.to_s("F")
        when Time, ActiveSupport::TimeWithZone then value.utc.iso8601
        when Date then value.iso8601
        else value
        end
      end
      Digest::SHA256.hexdigest(JSON.generate([ previous, *values ]))
    end

    # The signer's open pages and user 1's follow it: turning it on holds
    # the signer right away and turning it off lets them go.
    def refresh_screens
      [ signer_id, signer_id_previously_was, User::DATA_EXPORTER_ID ].compact.uniq.each do |id|
        Turbo::StreamsChannel.broadcast_refresh_to("completion_contract", id)
      end
      SystemPause.refresh_screens if saved_change_to_active? || saved_change_to_client_signed_at?
    end
end
