# Today closes from 8 p. m. (client, 2026-12-18: «¿Desde qué hora se puede
# cerrar el día de hoy? 8»; they finish at 10 or 11 p. m.). A past day
# closes at any time. Used by «Cerrar el día» (BusinessDayClose), a
# module's «Confirmar cierre» and «Cerrar combustible del día».
module ClosingHour
  TODAY_FROM = 20

  def self.open?(date, now: Time.current)
    return false if date.nil?

    date < now.to_date || now.hour >= TODAY_FROM
  end

  # "8:00 p. m.", for the screens.
  def self.label = I18n.t("shared.closing_hour", hour: TODAY_FROM - 12)

  # validate :closing_hour_reached, on: :create (the day's column).
  module Validation
    extend ActiveSupport::Concern

    class_methods do
      def validates_closing_hour(column)
        validate(on: :create) do
          date = public_send(column)
          errors.add(column, :before_closing_hour, hour: ClosingHour.label) if date && date >= Time.zone.today && !ClosingHour.open?(date)
        end
      end
    end
  end
end
