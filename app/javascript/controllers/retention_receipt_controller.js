import { Controller } from "@hotwired/stimulus"

// The retention receipt's quintals (the season's) and its value, quintals ×
// price, while it is filled in. Only a preview: the server works them out.
export default class extends Controller {
  static targets = ["season", "price", "quintals", "total"]
  static values = { quintals: Object }

  connect() { this.calculate() }

  calculate() {
    const quintals = parseFloat(this.quintalsValue[this.seasonTarget.value]) || 0
    const price = parseFloat(this.priceTarget.value) || 0
    this.quintalsTarget.textContent = this.format(quintals)
    this.totalTarget.textContent = price > 0 ? `L ${this.format(Math.round(quintals * price * 100) / 100)}` : "—"
  }

  format(value) {
    return value.toLocaleString("en-US", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
  }
}
