# A supplier that gives supplies on credit (client, 2026-12-18: «un catálogo
# específico para ese tipo de créditos»), with the interest it usually
# charges, if known: an entry on credit that names it starts with that
# interest, and it can be changed there. Deactivated, never deleted.
class CreditSupplier < ApplicationRecord
  include Auditable
  include LiveUpdates
  live_updates :sales

  has_many :supply_entries, dependent: :restrict_with_error

  normalizes :name, with: ->(value) { value.squish.presence }

  validates :name, presence: true, length: { maximum: 120 }, uniqueness: { case_sensitive: false }
  validates :credit_interest, inclusion: { in: SupplyEntry::CREDIT_INTERESTS }, allow_blank: true
  validates :interest_rate, numericality: { greater_than: 0, less_than: 100 }, if: :charges_interest?
  before_validation { self.interest_rate = nil unless charges_interest? }

  scope :active, -> { where(active: true) }
  scope :alphabetical, -> { order(:name) }

  def charges_interest? = credit_interest.present? && credit_interest != "none"

  def audit_label = name
end
