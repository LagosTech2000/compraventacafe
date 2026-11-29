import { Controller } from "@hotwired/stimulus"

// The satisfaction survey (Fernando, 2026-11-29): «¿Lo sienten completo?
// No» opens the list of what is missing (its fields then required), with
// «Agregar otra» from a <template>. Closed without sending (×, the
// backdrop, Escape), it counts as «Responder después»: not again until
// tomorrow. In the main user's test, nothing is posted.
export default class extends Controller {
  static targets = ["complete", "missing", "items", "item", "template"]
  static values = { preview: Boolean, postponeUrl: String }

  connect() {
    this.sent = false
    this.toggle()
  }

  disconnect() {
    if (this.sent || this.previewValue) return
    const token = document.querySelector("meta[name='csrf-token']")?.content
    fetch(this.postponeUrlValue, { method: "POST", keepalive: true, headers: { "X-CSRF-Token": token, Accept: "text/html" } })
  }

  submitted() {
    this.sent = true
  }

  toggle() {
    const missing = this.completeTargets.find((radio) => radio.checked)?.value === "false"
    this.missingTarget.hidden = !missing
    this.missingTarget.querySelectorAll("[data-required-when-missing]").forEach((field) => {
      field.required = missing
      field.disabled = !missing
    })
  }

  add() {
    const html = this.templateTarget.innerHTML.replace(/NEW_RECORD/g, String(Date.now()))
    this.itemsTarget.insertAdjacentHTML("beforeend", html)
    this.toggle()
    this.itemTargets[this.itemTargets.length - 1].querySelector("select")?.focus()
  }
}
