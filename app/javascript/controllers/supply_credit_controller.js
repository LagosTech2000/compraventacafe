import { Controller } from "@hotwired/stimulus"

// An entry of supplies on credit (Fernando, 2026-12-17): marked, what is
// paid now (method, account, invoice) hides and is not sent, and the
// interest shows; the rate only with interest, with a line on how it runs.
export default class extends Controller {
  static targets = ["checkbox", "cash", "credit", "interest", "rate", "rateHelp"]

  connect() {
    this.update()
  }

  update() {
    const credit = this.checkboxTarget.checked
    this.toggle(this.cashTargets, !credit)
    this.toggle(this.creditTargets, credit)
    const kind = this.hasInterestTarget ? this.interestTarget.value : "none"
    this.toggle(this.rateTargets, credit && kind !== "none")
    if (this.hasRateHelpTarget) this.rateHelpTarget.textContent = this.rateHelpTarget.dataset[kind] || ""
  }

  toggle(elements, shown) {
    elements.forEach((element) => {
      element.hidden = !shown
      element.querySelectorAll("input, select, textarea").forEach((input) => { input.disabled = !shown })
    })
  }
}
