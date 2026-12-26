require "rails_helper"

RSpec.describe CompletionContractsHelper do
  it "says the time since a date in months and days" do
    from = Date.new(2026, 10, 3)
    { from => "desde hoy", Date.new(2026, 10, 4) => "1 día", Date.new(2026, 11, 3) => "1 mes", Date.new(2026, 12, 26) => "2 meses y 23 días" }
      .each { |to, text| expect(helper.elapsed_time(from, to)).to eq(text) }
    expect(helper.elapsed_time(Date.new(2026, 1, 31), Date.new(2026, 2, 28))).to eq("1 mes")
  end
end
