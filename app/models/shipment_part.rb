# Part of a shipment sold to another buyer (Fernando, 2026-12-19: «el café
# que cubría el contrato se vendió y quedó más café en el camión que lo
# vendieron a otro precio»). The shipment's own buyer's scale is its first
# part; each other part is weighed on its own buyer's scale, with its own
# weight note, and sold apart (SaleIssuer), at once.
#
# Its net uses the same calculation as the shipment's buyer's scale. Its
# sale voided, the part is voided too: its pounds are back to «queda por
# vender» on the shipment. It is never deleted.
class ShipmentPart < ApplicationRecord
  include Auditable
  include LiveUpdates
  include DayLock
  live_updates :sales
  locks_day :received_on, free: %w[voided_at voided_by_id]

  INPUTS = Shipment::INPUTS

  belongs_to :shipment, inverse_of: :parts
  belongs_to :buyer
  belongs_to :created_by, class_name: "User"
  belongs_to :voided_by, class_name: "User", optional: true
  has_many :sale_lines, dependent: :restrict_with_error
  has_one :active_sale_line, -> { where(active: true) }, class_name: "SaleLine", inverse_of: :shipment_part
  has_one :sale, through: :active_sale_line
  # Expenses and costs that belong to this part only (Fernando, 2026-12-19).
  has_many :expenses, dependent: :restrict_with_error
  has_many :costs, class_name: "ShipmentCost", dependent: :restrict_with_error

  normalizes :weight_note_number, with: ->(value) { value.squish.presence }

  delegate :coffee_state, :cherry?, :human_coffee_state, to: :shipment

  validates :received_on, presence: true
  validates :received_on, not_in_future: true
  validates :weight_note_number, length: { maximum: 60 }
  validates :destination_gross_weight, numericality: { greater_than: 0, less_than: Shipment::MAX_WEIGHT }
  validates :destination_sacks, numericality: { only_integer: true, greater_than: 0, less_than: Shipment::MAX_SACKS }
  validate :inputs_given
  validate :received_after_departure
  validate :buyer_active, if: :will_save_change_to_buyer_id?
  validate :weight_note_once_per_buyer, if: -> { weight_note_number.present? && (will_save_change_to_weight_note_number? || will_save_change_to_buyer_id?) }
  validate :shipment_open, on: :create

  before_validation :clear_unused_inputs
  before_validation :calculate

  scope :active, -> { where(voided_at: nil) }

  def voided? = voided_at.present?
  def sold? = active_sale_line.present?

  # Its number on the shipment: the shipment's own buyer is part 1.
  def number = (shipment.parts.index(self) || shipment.parts.size) + 2

  def label = I18n.t("sales.shipment_parts.label", number:, buyer: buyer&.name)
  def audit_label = "#{shipment&.display_number} · #{label}"

  # Voided with its sale: its pounds are to sell again.
  def void!(user)
    update!(voided_at: Time.current, voided_by: user)
  end

  private
    def clear_unused_inputs
      return unless shipment

      if cherry?
        self.destination_humidity_percent = self.destination_damage_percent = nil
      else
        self.destination_damage_percent ||= 0
        self.destination_yield_factor = nil
      end
    end

    def calculate
      return unless shipment && destination_gross_weight.present? && destination_sacks.present?

      inputs = cherry? ? [ destination_yield_factor ] : [ destination_humidity_percent, destination_damage_percent ]
      return unless inputs.all?(&:present?)

      calculation = PurchaseCalculation.new(coffee_state:, gross_weight: destination_gross_weight, price_per_pound: 0,
                                            humidity_percent: destination_humidity_percent, damage_percent: destination_damage_percent,
                                            yield_factor: destination_yield_factor, counted_sacks: destination_sacks,
                                            tare_per_sack: PurchaseCalculation::BUYER_TARE_PER_SACK)
      self.destination_tare = calculation.tare
      self.destination_net_weight = calculation.net_weight
    end

    def inputs_given
      return unless shipment

      if cherry?
        errors.add(:destination_yield_factor, :invalid) unless destination_yield_factor.present? && destination_yield_factor.positive? && destination_yield_factor <= 1
      else
        %w[humidity_percent damage_percent].each do |input|
          value = self["destination_#{input}"]
          errors.add(:"destination_#{input}", :invalid) unless value.present? && value >= 0 && value < 100
        end
      end
    end

    def received_after_departure
      return unless received_on && shipment&.departed_at

      errors.add(:received_on, :before_departure) if received_on < shipment.departed_at.to_date
    end

    def buyer_active
      errors.add(:buyer, :inactive) if buyer && !buyer.active?
    end

    # The same weight note of one buyer is never on two weighings: shipments or parts.
    def weight_note_once_per_buyer
      note = weight_note_number.gsub(/\s/, "").upcase.sub(/\A0+/, "")
      other = Shipment.weight_note_taken(buyer_id, note, except_part: self)
      errors.add(:weight_note_number, :taken_by, number: other.display_number) if other
    end

    # Only of a shipment weighed at destination with coffee still to sell.
    def shipment_open
      return unless shipment

      errors.add(:base, :shipment_closed) unless shipment.received? && !shipment.voided? && shipment.parts_finished_at.nil? && shipment.shipment_return.nil?
    end
end
