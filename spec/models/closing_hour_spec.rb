require "rails_helper"

# Today closes from 8 p. m. (client, 2026-12-18); a past day, any time.
RSpec.describe ClosingHour do
  include ActiveSupport::Testing::TimeHelpers

  let(:admin) { create(:user, :admin) }

  it "opens today at 8 p. m. and a past day at any time" do
    travel_to Time.zone.local(2026, 12, 18, 19, 59) do
      expect(described_class.open?(Time.zone.today)).to be(false)
      expect(described_class.open?(Time.zone.yesterday)).to be(true)
    end
    travel_to Time.zone.local(2026, 12, 18, 20, 0) do
      expect(described_class.open?(Time.zone.today)).to be(true)
    end
  end

  it "keeps today's «Cerrar el día», «Confirmar cierre» and fuel close until 8 p. m." do
    travel_to Time.zone.local(2026, 12, 18, 15, 0) do
      today = Time.zone.today
      close = BusinessDayClose.new(closed_on: today, closed_by: admin)
      expect(close).not_to be_valid
      expect(close.errors[:closed_on].join).to include("desde las 8:00 p. m.")
      expect(DailyCloseConfirmation.new(module_key: "trading", day: today, confirmed_by: admin)).not_to be_valid
      expect(FuelDayClose.new(day: today, closed_by: admin)).not_to be_valid
      expect(FuelDayClose.new(day: today - 1, closed_by: admin)).to be_valid
    end
    travel_to Time.zone.local(2026, 12, 18, 21, 0) do
      expect(BusinessDayClose.new(closed_on: Time.zone.today, closed_by: admin)).to be_valid
      expect(DailyCloseConfirmation.new(module_key: "trading", day: Time.zone.today, confirmed_by: admin)).to be_valid
    end
  end
end
