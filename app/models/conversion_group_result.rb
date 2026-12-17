# One result for several processes (client, 2026-12-17: «las salidas de los
# procesos van para 1 o 2 secadoras»; Fernando: «agrupar procesos del mismo
# estado, sumarse, hacer un total y promediar sus campos»). Only processes
# in process of the same kind (the state that goes in) and the same place.
#
# What goes in is their sum (gross, net, sacks) and their estimated yield
# and humidity on entering are averaged, weighted by their gross pounds. The
# result is weighed once (gross, sacks, humidity, damage) and split among
# them by the gross pounds each put in (Fernando, 2026-12-17: «por brutas
# que entraron»): the last one takes what rounding left, so the parts add
# up to the total. Each process keeps its own result (net, cost, lots) and
# they share `result_group`; taking it off one takes it off all.
class ConversionGroupResult
  include ActiveModel::Model
  include ActiveModel::Attributes

  attribute :finished_at, :datetime
  attribute :output_warehouse_id, :integer
  attribute :output_gross_weight, :decimal
  attribute :output_sacks, :integer
  attribute :output_humidity_percent, :decimal
  attribute :output_damage_percent, :decimal

  attr_reader :conversions
  attr_accessor :user

  validates :finished_at, presence: true
  validates :output_gross_weight, numericality: { greater_than: 0, less_than: CoffeeConversion::MAX_WEIGHT }
  validates :output_sacks, numericality: { only_integer: true, greater_than: 0, less_than: CoffeeConversion::MAX_SACKS }
  validates :output_humidity_percent, numericality: { greater_than_or_equal_to: 0, less_than: 100 }
  validates :output_damage_percent, numericality: { greater_than_or_equal_to: 0, less_than: 100 }, allow_nil: true
  validate :processes_fit

  def self.model_name = ActiveModel::Name.new(self, nil, "ConversionGroupResult")
  def self.human_attribute_name(attribute, options = {}) = CoffeeConversion.human_attribute_name(attribute, options)

  # In-process processes that may go together: { [from_state, site] => [conversions] }, two or more.
  def self.groups(scope)
    scope.in_process.where.not(processing_site_id: nil).includes(:processing_site).order(:number)
         .group_by { [ it.from_state, it.processing_site ] }.select { |_, list| list.size > 1 }
  end

  def initialize(conversions:, **attributes)
    @conversions = conversions.sort_by(&:number)
    super(**attributes)
  end

  def first = conversions.first
  def from_state = first&.from_state
  def to_state = first&.to_state
  def processing_site = first&.processing_site

  # What went in, added up.
  def input_gross = conversions.sum(0.to_d) { it.input_gross_weight.to_d }
  def input_net = conversions.sum(0.to_d) { it.input_net_weight.to_d }
  def input_sacks = conversions.sum { it.input_sacks.to_i }

  # Weighted by the gross pounds each put in; nil when none has it.
  def estimated_yield_percent = weighted_average(:estimated_yield_percent)
  def input_humidity_percent = weighted_average(:input_humidity_percent)
  def estimated_output_gross = conversions.sum(0.to_d) { it.estimated_output_gross.to_d }.round(2)

  # The share of each one (by gross pounds that went in), in percent.
  def share_percent(conversion) = input_gross.positive? ? (conversion.input_gross_weight.to_d * 100 / input_gross).round(2) : 0

  # Registers the result in every process, all or nothing.
  def save
    return false unless valid?

    key = SecureRandom.uuid
    CoffeeConversion.transaction do
      conversions.zip(split(output_gross_weight.to_d, 2), split_sacks).each do |conversion, gross, sacks|
        conversion.assign_attributes(finished_at:, output_warehouse_id: output_warehouse_id || conversion.warehouse_id, output_gross_weight: gross,
                                     output_sacks: sacks, output_humidity_percent:, output_damage_percent:, finished_by: user, result_group: key)
        conversion.finishing = true
        next if conversion.save

        conversion.errors.full_messages.each { errors.add(:base, I18n.t("sales.conversion_group_results.process_error", number: conversion.display_number, message: it)) }
        raise ActiveRecord::Rollback
      end
    end
    errors.empty?
  end

  private
    def weighted_average(attribute)
      with = conversions.select { it.public_send(attribute) }
      gross = with.sum(0.to_d) { it.input_gross_weight.to_d }
      return nil unless gross.positive?

      (with.sum(0.to_d) { it.public_send(attribute).to_d * it.input_gross_weight.to_d } / gross).round(2)
    end

    # `total` split by the gross pounds that went in; the last takes what rounding left.
    def split(total, precision)
      parts = conversions[0...-1].map { (total * it.input_gross_weight.to_d / input_gross).round(precision) }
      parts << (total - parts.sum(0.to_d)).round(precision)
    end

    # Whole sacks, by the same share (largest remainders), at least one each.
    def split_sacks
      exact = conversions.map { output_sacks.to_d * it.input_gross_weight.to_d / input_gross }
      parts = exact.map { [ it.floor, 1 ].max }
      left = output_sacks - parts.sum
      exact.each_with_index.sort_by { |value, _| -(value - value.floor) }.each do |_, index|
        break if left <= 0

        parts[index] += 1
        left -= 1
      end
      # The «at least one» may have given too many: off the ones most above their share.
      while left.negative?
        index = parts.each_index.select { parts[it] > 1 }.max_by { parts[it] - exact[it] }
        parts[index] -= 1
        left += 1
      end
      parts
    end

    def processes_fit
      if conversions.size < 2
        errors.add(:base, :too_few)
      elsif conversions.any? { !it.in_process? }
        errors.add(:base, :not_in_process)
      elsif conversions.map { [ it.from_state, it.processing_site_id ] }.uniq.size > 1 || processing_site.nil?
        errors.add(:base, :mixed)
      elsif output_sacks.to_i.positive? && output_sacks < conversions.size
        errors.add(:output_sacks, :fewer_than_processes, count: conversions.size)
      end
    end
end
