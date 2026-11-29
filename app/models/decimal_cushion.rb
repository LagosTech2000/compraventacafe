# «Modo colchón» (Fernando, 2026-11-29): on Comercialización's Resumen, for
# the users who turn it on, pounds, quintals and lempiras show without
# decimals, always towards zero (4,299.86 → 4,299; −5.86 → −5), and what was
# cut adds up, by unit, in the «colchón de decimales» at the page's foot
# (with its sign). Only that page: the helpers cut while the view has one
# (@cushion, set by Sales::HomeController). Percentages keep their decimals.
class DecimalCushion
  UNITS = %i[pounds quintals money].freeze

  def initialize
    @cut = UNITS.to_h { [ it, 0.to_d ] }
  end

  # The value without decimals; what was cut goes to the cushion.
  def cut(unit, value)
    return value if value.nil?

    exact = BigDecimal(value.to_s)
    whole = exact.truncate
    @cut[unit] += exact - whole
    whole
  end

  def total(unit) = @cut.fetch(unit)
end
