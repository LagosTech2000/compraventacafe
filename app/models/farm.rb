# A farm of the business, or of a producer (producer_id): the farm their
# coffee comes from, which purchases name. Names are unique among the
# business's farms and, apart, among each producer's own (two producers can
# both have a "Finca El Paraíso"). The business's farm payrolls (Payroll)
# pay the people who work it. A farm with payrolls is deactivated, never deleted.
#
# Its coffee varieties and its plots («Lote 1»…, each with its land and
# varieties) since 2026-11-15 (Fernando): the plots are written in the
# farm's own form.
class Farm < ApplicationRecord
  include HasAddress
  include Auditable
  include HasVarieties

  belongs_to :producer, optional: true
  has_many :payrolls, dependent: :restrict_with_error
  has_many :purchases, dependent: :restrict_with_error
  has_many :retention_receipts, dependent: :restrict_with_error
  has_many :plots, -> { order(:name) }, class_name: "FarmPlot", dependent: :destroy, inverse_of: :farm
  accepts_nested_attributes_for :plots, allow_destroy: true, reject_if: :blank_plot?

  normalizes :name, with: ->(value) { value.squish.presence }
  normalizes :observations, with: FieldFormats::STRIP
  normalizes :area_unit, with: ->(value) { value.presence }

  validates :name, presence: true, length: { maximum: 100 }, uniqueness: { case_sensitive: false, scope: :producer_id }
  validates :observations, length: { maximum: 500 }
  # Its land, optional: a figure in the unit chosen (FarmArea).
  validates :area_value, numericality: { greater_than: 0, less_than: 10**9 }, allow_nil: true
  validates :area_unit, inclusion: { in: FarmArea::UNITS }, if: :area_value
  before_validation { self.area_unit = nil if area_value.nil? }
  validate :owner_kept_with_records, on: :update
  validate :plots_in_use_kept

  scope :ordered, -> { order(:name) }
  scope :active, -> { where(active: true) }
  scope :of_business, -> { where(producer_id: nil) }

  # A producer's farm, found by name (any case, extra spaces) or created:
  # what the producer form and the backfill do with a farm written by hand.
  def self.for_producer(producer, name)
    name = name.to_s.squish
    return if name.empty?

    producer.farms.find_by("LOWER(name) = ?", name.downcase) || producer.farms.create!(name:)
  end

  # In a purchase's farm list: the business's say so (an owner sees both).
  def purchase_label = producer_id ? name : I18n.t("farms.purchase_label", name:)

  # In lists that mix both: a producer's farm says whose it is.
  def display_name = producer ? "#{name} · #{producer.full_name}" : name

  def audit_label = name

  # What is still empty, for the notice of a purchase that names the farm
  # (Fernando, 2026-10-18: like Producer#missing_fields). Only a notice:
  # none of them is required.
  def missing_fields
    fields = []
    fields << self.class.human_attribute_name(:area_value) if area_value.blank?
    fields << I18n.t("addresses.title") if [ department_id, municipality_id, address_line ].any?(&:blank?)
    fields << I18n.t("addresses.map.title") unless located?
    fields
  end

  # Its land in every unit (FarmArea), or nil when it was not written.
  def area = (FarmArea.new(area_value, area_unit) if area_value && FarmArea::UNITS.include?(area_unit))

  # Who it belongs to can change while nothing names it yet.
  def owner_locked? = persisted? && (purchases.exists? || payrolls.exists? || retention_receipts.exists?)

  # Its active plots for a form that picks one (a purchase): [id, name].
  def plot_options = plots.select(&:active?).map { [ it.id, it.name ] }

  private
    def blank_plot?(attributes)
      attributes["id"].blank? && attributes.except("_destroy", "variety_ids").values.all?(&:blank?) && Array(attributes["variety_ids"]).compact_blank.empty?
    end

    # A plot a purchase names is deactivated, not removed.
    def plots_in_use_kept
      plots.select(&:marked_for_destruction?).each do |plot|
        errors.add(:plots, :in_use, name: plot.name) if plot.persisted? && plot.purchases.exists?
      end
    end

    def owner_kept_with_records
      errors.add(:producer, :locked) if will_save_change_to_producer_id? && owner_locked?
    end
end
