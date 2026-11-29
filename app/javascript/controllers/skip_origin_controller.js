import { Controller } from "@hotwired/stimulus"

// «Sin báscula local» on a shipment (administrators, Fernando, 2026-11-12):
// checked, the local scale's fieldset hides and is disabled as a whole (its
// fields are neither sent nor required); unchecked, each field is again as
// the weighing calculator left it. Checked, the shipment takes its lots'
// weight and asks only the sacks (Fernando, 2026-11-29).
export default class extends Controller {
  static targets = ["toggle", "fields", "lots"]

  connect() {
    this.update()
  }

  update() {
    const skip = this.toggleTarget.checked
    this.fieldsTarget.hidden = skip
    this.fieldsTarget.disabled = skip
    // Without the scale, its weight is its lots': only the sacks are typed (Fernando, 2026-11-29).
    if (this.hasLotsTarget) {
      this.lotsTarget.hidden = !skip
      this.lotsTarget.querySelectorAll("input").forEach((input) => { input.disabled = !skip })
    }
  }
}
