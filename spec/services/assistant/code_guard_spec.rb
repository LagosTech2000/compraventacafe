require "rails_helper"

RSpec.describe Assistant::CodeGuard do
  it "lets plain Spanish answers through" do
    [
      "Ve a Compra de café → Compras y toca «Nueva compra»; luego elige el productor.",
      "1. Selecciona la factura.\n2. Toca **«Anular»** y escribe el motivo.",
      "Para borrar la persona, primero quita sus compras (si tiene)."
    ].each { expect(described_class.code?(it)).to be(false), it }
  end

  it "catches code of any kind" do
    [
      "```ruby\nPurchase.find(1)\n```",
      "Usa <script>alert(1)</script>",
      "SELECT * FROM purchases WHERE id = 1",
      "def total(x)\n  x\nend",
      "Corre bin/rails console y escribe Purchase.where(id: 1)",
      "const x = 1",
      "{ a => b }"
    ].each { expect(described_class.code?(it)).to be(true), it }
  end

  it "lets every formula of «Cómo se calcula» through: the assistant repeats them" do
    formulas = Assistant::Knowledge.new(create(:user, :admin)).guides.values.flat_map { Array(it[:formulas]) }
    expect(formulas).not_to be_empty
    expect(formulas.select { described_class.code?(it) }).to be_empty
  end
end
