# What the retention receipt prints of the producer and of the business,
# filled in one window from the receipt itself (Fernando, 2026-12-24): what
# is still empty, and saving both together. The business's part is only for
# administrators (Configuración del sitio).
class RetentionDetails
  attr_reader :producer, :season, :setting

  delegate :person, to: :producer

  def initialize(producer, season:, setting: SiteSetting.current)
    @producer = producer
    @season = season
    @setting = setting
  end

  # The names of the empty ones, as the notice says them.
  def missing = missing_of_producer + missing_of_business

  def missing_of_producer
    fields = %i[rtn phone address_line department municipality].select { person.public_send(it).blank? }.map { Person.human_attribute_name(it) }
    fields.unshift(Producer.human_attribute_name(:ihcafe_code)) if producer.ihcafe_code.blank?
    fields
  end

  def missing_of_business
    fields = %i[owner_name rtn ihcafe_code].select { setting.public_send(it).blank? }.map { SiteSetting.human_attribute_name(it) }
    fields << I18n.t("trading.retention_details.license", season: season.label) if setting.operating_license(season).blank?
    fields
  end

  # All or nothing; nil leaves that side as it is.
  def update(producer_attributes:, setting_attributes:)
    producer.assign_attributes(producer_attributes) if producer_attributes
    setting.assign_attributes(setting_attributes) if setting_attributes
    records = [ (producer if producer_attributes), (setting if setting_attributes) ].compact
    return false unless records.map(&:valid?).all?

    ActiveRecord::Base.transaction { records.each(&:save!) }
    true
  end
end
