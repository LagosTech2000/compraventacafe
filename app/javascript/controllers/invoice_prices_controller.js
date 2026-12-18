import { Controller } from "@hotwired/stimulus"

// «Facturar compras» (client, 2026-12-18): a price per pound for the whole
// invoice fills every marked purchase; each one can still be changed. Each
// row's money and the invoice's total follow as a preview (the server
// recalculates). A marked purchase needs its price; an unmarked one sends
// none.
export default class extends Controller {
  static targets = ["invoicePrice", "row", "total"]

  connect() {
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.update()
  }

  // Typed for the whole invoice: every marked purchase takes it.
  applyToAll() {
    const price = this.invoicePriceTarget.value
    this.rowTargets.forEach((row) => {
      if (this.checkbox(row).checked) this.priceInput(row).value = price
    })
    this.update()
  }

  update() {
    let total = 0
    this.rowTargets.forEach((row) => {
      const marked = this.checkbox(row).checked
      const input = this.priceInput(row)
      input.disabled = !marked
      input.required = marked
      const price = parseFloat(input.value)
      const priced = price > 0
      const net = parseFloat(row.dataset.net) || 0
      const damage = parseFloat(row.dataset.damage)
      const amount = priced ? Math.round(net * price * 100) / 100 : null
      this.show(row, "amount", amount)
      if (!Number.isNaN(damage)) this.show(row, "damageAmount", priced ? Math.round(damage * price * 100) / 100 : null)
      if (marked && amount !== null) total += amount - (parseFloat(row.dataset.loans) || 0)
    })
    if (this.hasTotalTarget) {
      this.totalTarget.textContent = `L ${this.money.format(total)}`
      this.totalTarget.dataset.amount = total.toFixed(2)
    }
  }

  show(row, name, value) {
    const cell = row.querySelector(`[data-invoice-prices-cell="${name}"]`)
    if (cell) cell.textContent = value === null ? cell.dataset.pending : `L ${this.money.format(value)}`
  }

  checkbox(row) { return row.querySelector("input[type=checkbox]") }

  priceInput(row) { return row.querySelector("[data-invoice-prices-price]") }
}
