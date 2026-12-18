import { Controller } from "@hotwired/stimulus"

// «Despachar combustible» (Fernando, 2026-12-18): picking a vehicle starts on
// the supply it took last time (or the only one there is); each quantity
// warns past what is in the warehouse (the server refuses it) and the cost
// is what was typed at the average cost of what came in. The purchase shows
// only when the vehicle chosen went for coffee on the day chosen. At least
// one quantity is asked.
export default class extends Controller {
  static targets = [ "vehicle", "quantity", "cost", "day", "purchase", "purchaseField" ]
  static values = { overText: String, noneText: String }

  connect() {
    this.filterPurchases()
    this.update()
  }

  pickVehicle(event) {
    this.filterPurchases()
    if (this.typed().length > 0) return
    const last = event.target.dataset.lastSupply
    const open = this.quantityTargets.filter((input) => !input.disabled)
    const start = open.find((input) => input.dataset.supplyId === last) || (open.length === 1 ? open[0] : null)
    start?.focus()
  }

  // Only the purchases of the vehicle and day chosen; one of another is unpicked.
  filterPurchases() {
    if (!this.hasPurchaseTarget) return
    const vehicle = this.vehicleTargets.find((radio) => radio.checked)?.value
    const day = this.dayTarget.value
    let shown = 0
    Array.from(this.purchaseTarget.options).forEach((option) => {
      if (!option.value) return
      const fits = option.dataset.vehicleId === vehicle && option.dataset.day === day
      option.hidden = !fits
      option.disabled = !fits
      if (fits) shown += 1
      else if (option.selected) this.purchaseTarget.value = ""
    })
    this.purchaseFieldTarget.hidden = shown === 0
    this.purchaseTarget.disabled = shown === 0
  }

  update() {
    let cost = 0
    this.quantityTargets.forEach((input) => {
      const quantity = parseFloat(input.value) || 0
      const stock = Number(input.dataset.stock)
      const over = input.closest("[data-fuel-supply]").querySelector("[data-line-field='over']")
      const tooMuch = !input.disabled && quantity > stock
      over.hidden = !tooMuch
      over.textContent = tooMuch ? this.overTextValue.replace("%{quantity}", `${this.number(stock)} ${input.dataset.unit}`) : ""
      cost += quantity * (parseFloat(input.dataset.cost) || 0)
    })
    if (this.hasCostTarget) this.costTarget.textContent = `L ${this.number(Math.round(cost * 100) / 100, 2)}`

    // At least one quantity: the message goes on the first one that can be typed.
    const open = this.quantityTargets.filter((input) => !input.disabled)
    open.forEach((input, index) => input.setCustomValidity(index === 0 && this.typed().length === 0 ? this.noneTextValue : ""))
  }

  typed() {
    return this.quantityTargets.filter((input) => !input.disabled && input.value !== "")
  }

  number(value, decimals = null) {
    const options = decimals === null ? { maximumFractionDigits: 2 } : { minimumFractionDigits: decimals, maximumFractionDigits: decimals }
    return value.toLocaleString("en-US", options)
  }
}
