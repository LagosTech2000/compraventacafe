import { Controller } from "@hotwired/stimulus"

// «Utilidad» (ProfitSheet), on its form: flipping a switch or changing a
// date sends it at once and the server answers the figures as a turbo
// stream. What was asked goes in the address too, so a live refresh
// (LiveUpdates) or a reload comes back the same; and the switches off are
// kept in this browser, so another period or another day starts with them.
export default class extends Controller {
  static targets = ["toggle", "off", "period", "date"]
  static values = { storage: String, presets: Object }

  connect() {
    if (new URL(window.location.href).searchParams.has("off")) return

    const saved = this.saved()
    if (saved !== null && saved !== this.offTarget.value) this.turnOff(saved.split(","))
  }

  preset({ params }) {
    this.turnOff(this.presetsValue[params.preset])
  }

  turnOff(keys) {
    this.toggleTargets.forEach((toggle) => { toggle.checked = !keys.includes(toggle.dataset.key) })
    this.send()
  }

  // Typed dates are no longer the named period.
  changed({ target }) {
    if (this.dateTargets.includes(target)) this.periodTarget.value = ""
    this.send()
  }

  send() {
    this.offTarget.value = this.toggleTargets.filter((toggle) => !toggle.checked).map((toggle) => toggle.dataset.key).join(",")
    try { window.localStorage.setItem(this.storageValue, this.offTarget.value) } catch { /* private browsing */ }
    // A date half typed waits, without a complaint.
    if (!this.element.checkValidity()) return

    const url = new URL(this.element.action)
    url.search = new URLSearchParams(new FormData(this.element))
    window.history.replaceState(window.history.state, "", url)
    this.element.requestSubmit()
  }

  saved() {
    try { return window.localStorage.getItem(this.storageValue) } catch { return null }
  }
}
