# «Comprobante de retención»: what a producer is given at the end of the
# season (Fernando, 2026-12-24; the IHCAFE's «Comprobante de compra de café»
# was only the reference for what it says). Its quintals are the season's
# ones without café corriente (ProducerProfile says the same figure), of
# every purchase whoever registered it; its price per quintal is typed when
# making it. Both are kept: a purchase edited or voided later does not
# change a paper already given.
#
# Only a paper: it moves no money, coffee nor the producer's quintals.
# One per producer and season, never edited: an administrator voids it,
# with a reason, and another one is made. It keeps its number.
class RetentionReceipt < ApplicationRecord
  include Auditable
  include OwnedRecord
  include LiveUpdates
  live_updates :trading

  # Fixed key for the advisory lock that serializes its numbering.
  NUMBERING_LOCK_KEY = 7_301_024

  belongs_to :producer
  belongs_to :farm, optional: true
  belongs_to :created_by, class_name: "User"
  belongs_to :voided_by, class_name: "User", optional: true

  normalizes :void_reason, with: ->(value) { value.squish.presence }

  validates :season_year, presence: true
  validates :issued_on, presence: true
  validates :issued_on, not_in_future: true
  validates :price_per_quintal, numericality: { greater_than: 0, less_than: 1_000_000 }
  validates :void_reason, length: { maximum: 200 }
  validate :one_per_season, :some_quintals, :farm_of_producer, on: :create

  before_validation :calculate, on: :create
  before_create :assign_number

  scope :active, -> { where(voided_at: nil) }
  scope :newest_first, -> { order(number: :desc) }

  # { season_year => quintals } a producer sold, without café corriente nor
  # voided purchases.
  def self.quintals_by_season(producer)
    Purchase.active.where(producer_id: producer.id, common_coffee: false).group(:season_year).sum(:net_weight)
            .transform_values { PurchaseCalculation.quintals(it) }.select { |_, quintals| quintals.positive? }
  end

  # The ones a receipt can still be made for, newest season first.
  def self.pending_seasons(producer)
    taken = active.where(producer_id: producer.id).pluck(:season_year)
    quintals_by_season(producer).except(*taken).sort.reverse.to_h
  end

  def season = (Season.new(season_year) if season_year)
  def voided? = voided_at.present?
  def display_number = format("%04d", number)
  def audit_label = "#{display_number} · #{producer.full_name}"

  # What the producer's purchases say today, when it is no longer what the
  # receipt says.
  def changed_quintals
    today = self.class.quintals_by_season(producer).fetch(season_year, 0.to_d)
    today unless voided? || today == quintals
  end

  def void!(user, reason:)
    errors.clear
    with_lock do
      errors.add(:base, :already_voided) if voided?
      errors.add(:void_reason, :blank) if reason.to_s.squish.empty?
      raise ActiveRecord::RecordInvalid, self if errors.any?

      update!(voided_at: Time.current, voided_by: user, void_reason: reason)
    end
  end

  private
    def calculate
      return unless producer && season_year

      self.quintals = self.class.quintals_by_season(producer).fetch(season_year, 0.to_d)
      self.total = (quintals * price_per_quintal.to_d).round(2)
    end

    def one_per_season
      other = self.class.active.find_by(producer_id:, season_year:)
      errors.add(:season_year, :taken_by, number: other.display_number) if other
    end

    def some_quintals
      errors.add(:season_year, :no_quintals) if season_year && !quintals.to_d.positive?
    end

    def farm_of_producer
      errors.add(:farm, :invalid) if farm && farm.producer_id != producer_id
    end

    def assign_number
      self.class.connection.execute("SELECT pg_advisory_xact_lock(#{NUMBERING_LOCK_KEY})")
      self.number = (self.class.maximum(:number) || 0) + 1
    end
end
