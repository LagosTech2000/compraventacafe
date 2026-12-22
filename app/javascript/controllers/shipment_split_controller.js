import { Controller } from "@hotwired/stimulus"

// «Repartir el camión» (Fernando, 2026-12-21): every buyer of a shipment in
// one screen. Each row's net (its buyer's scale, as ShipmentPart and
// PurchaseCalculation: tare = sacks × ½ lb; parchment (gross − tare) ×
// (1 − humidity%) × (1 − damage%); cherry (gross − tare) × yield) and its
// amount (quintal: net ÷ lb per quintal × price; pound: net × price, to the
// cent, as Sale.amount_for); what came back (local tare, 1 lb per sack);
// and the bar: what the truck carried, what was split and what is left. A
// preview only: the server calculates again and never blocks on «se pasa».
export default class extends Controller {
  static targets = ["rows", "rowTemplate", "row", "back", "rest", "split", "returned", "left", "over", "salesTotal",
                    "splitBar", "returnedBar", "leftBar"]
  static values = { carried: Number, done: Number, coffeeState: String, buyerTare: Number, localTare: Number }

  connect() {
    this.pounds = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.update()
  }

  addRow() {
    const html = this.rowTemplateTarget.innerHTML.replace(/NEW_ROW/g, String(Date.now()))
    this.rowsTarget.insertAdjacentHTML("beforeend", html)
    this.rowTargets[this.rowTargets.length - 1].querySelector("select, input")?.focus()
    this.update()
  }

  removeRow(event) {
    event.target.closest("[data-shipment-split-target~='row']").remove()
    this.update()
  }

  update() {
    let split = this.doneValue
    let sales = 0
    this.rowTargets.forEach((row) => {
      const net = row.dataset.fixedNet ? parseFloat(row.dataset.fixedNet) : this.net(row, this.buyerTareValue)
      if (!row.dataset.fixedNet) this.text(row, "net", net === null ? "—" : `${this.pounds.format(net)} lb`)
      const amount = this.amount(row, net)
      this.text(row, "amount", amount === null ? "—" : `L ${this.money.format(amount)}`)
      if (amount !== null) sales += amount
      this.toggleQuintal(row)
      if (net !== null) split += net
    })
    const returned = this.returning() ? (this.net(this.backTarget, this.localTareValue) || 0) : 0
    if (this.hasBackTarget) {
      this.backTarget.hidden = !this.returning()
      this.backTarget.querySelectorAll("input, select").forEach((input) => { input.disabled = !this.returning() || input.dataset.off === "true" })
    }
    // What the sales add up to, for «Revisar antes de guardar».
    sales = Math.round(sales * 100) / 100
    if (this.hasSalesTotalTarget) {
      this.salesTotalTarget.textContent = sales > 0 ? `L ${this.money.format(sales)}` : "—"
      this.salesTotalTarget.dataset.amount = sales > 0 ? sales.toFixed(2) : ""
    }
    const carried = this.carriedValue
    const left = Math.round((carried - split - returned) * 100) / 100
    this.splitTarget.textContent = `${this.pounds.format(split)} lb`
    this.returnedTarget.textContent = `${this.pounds.format(returned)} lb`
    this.leftTarget.textContent = `${this.pounds.format(Math.max(left, 0))} lb`
    this.overTarget.hidden = !(carried > 0 && left < 0)
    const percent = (pounds) => (carried > 0 ? Math.min(Math.max(pounds * 100 / carried, 0), 100) : 0)
    this.splitBarTarget.style.width = `${percent(split)}%`
    this.returnedBarTarget.style.width = `${percent(returned)}%`
    this.leftBarTarget.style.width = `${percent(Math.max(left, 0))}%`
  }

  net(element, tarePerSack) {
    const gross = this.number(element, "gross")
    const sacks = Math.trunc(this.number(element, "sacks"))
    if (!(gross > 0) || !(sacks >= 0)) return null
    let factor
    if (this.coffeeStateValue === "cherry") {
      factor = this.number(element, "yield")
      if (!(factor > 0)) return null
    } else {
      const humidity = this.number(element, "humidity")
      const damage = this.field(element, "damage")?.value.trim() === "" ? 0 : this.number(element, "damage")
      if (!(humidity >= 0) || !(damage >= 0)) return null
      factor = (1 - humidity / 100) * (1 - damage / 100)
    }
    return Math.round(Math.max((gross - sacks * tarePerSack) * factor, 0) * 100) / 100
  }

  amount(row, net) {
    const price = this.number(row, "price")
    if (net === null || !(price > 0) || !this.field(row, "unit")) return null
    const quintal = this.field(row, "unit").value === "quintal"
    const pounds = this.number(row, "quintalPounds")
    if (quintal && !(pounds > 0)) return null
    return Math.round((quintal ? net / pounds * price : net * price) * 100) / 100
  }

  toggleQuintal(row) {
    const unit = this.field(row, "unit")
    const box = row.querySelector("[data-field-box='quintalPounds']")
    if (!unit || !box) return
    box.hidden = unit.value !== "quintal"
  }

  returning() {
    return this.restTargets.find((radio) => radio.checked)?.value === "return"
  }

  field(element, name) {
    return element.querySelector(`[data-field='${name}']`)
  }

  number(element, name) {
    const input = this.field(element, name)
    return input ? parseFloat(input.value) : NaN
  }

  text(element, name, value) {
    const target = element.querySelector(`[data-show='${name}']`)
    if (target) target.textContent = value
  }
}
