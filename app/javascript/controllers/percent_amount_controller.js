import { Controller } from "@hotwired/stimulus"

// A share of an advance typed as a % of it or as lempiras (Fernando,
// 2026-11-30: «no solo de porcentaje sino de cantidad también»): typing in
// one fills the other, and «by» remembers which one was typed, so the
// server keeps that one as it is and works out the other.
export default class extends Controller {
  static targets = ["percent", "amount", "by"]
  static values = { base: Number }

  percentTyped() {
    const percent = parseFloat(this.percentTarget.value)
    this.byTarget.value = "percent"
    this.amountTarget.value = percent > 0 ? (Math.round(this.baseValue * percent) / 100).toFixed(2) : ""
  }

  amountTyped() {
    const amount = parseFloat(this.amountTarget.value)
    this.byTarget.value = "amount"
    this.percentTarget.value = amount > 0 && this.baseValue > 0 ? String(Math.max(Math.round(amount * 1000000 / this.baseValue) / 10000, 0.0001)) : ""
  }
}
