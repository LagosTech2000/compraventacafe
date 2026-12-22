import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// «Abonar con facturas» (client, 2026-12-21): each marked purchase of the
// pending invoices gives a % of it or an amount (percent_amount_controller.js
// fills one from the other) to the loan. Each row says what is left to the
// purchase; together they never pass what the loan owes. «Registrar
// abonos» stays off while none is marked or something passes, and says
// why. Changing the date reloads with the debt on that date. The server
// checks it all again.
export default class extends Controller {
  static targets = ["row", "total", "remaining", "reason", "submit"]
  static values = { owed: Number, texts: Object, reloadUrl: String }

  connect() {
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.update()
  }

  update() {
    let total = 0
    let marked = 0
    let reason = null
    const byInvoice = {}

    this.rowTargets.forEach((row) => {
      const box = row.querySelector("input[type=checkbox]")
      const inputs = row.querySelectorAll("input[name$='[percent]'], input[name$='[amount]'], input[name$='[by]']")
      inputs.forEach((input) => { input.disabled = !box.checked })
      const note = row.querySelector("[data-share-note]")
      note.classList.remove("text-danger")
      note.textContent = ""
      if (!box.checked) return

      const available = parseFloat(row.dataset.available)
      const amount = this.round(parseFloat(row.querySelector("input[name$='[amount]']").value))
      if (!(amount > 0)) { reason ||= "reason_empty"; return }

      marked++
      total += amount
      byInvoice[row.dataset.invoice] = (byInvoice[row.dataset.invoice] || 0) + amount
      if (amount > available + 0.005) {
        note.textContent = this.textsValue.over_purchase.replace("%{amount}", this.format(available))
        note.classList.add("text-danger")
        reason ||= "reason_over_purchase"
      } else {
        note.textContent = this.textsValue.left.replace("%{amount}", this.format(available - amount))
      }
    })

    // Two purchases of one invoice never pass what the invoice still pays out.
    this.rowTargets.forEach((row) => {
      if (byInvoice[row.dataset.invoice] > parseFloat(row.dataset.invoiceDue) + 0.005) reason ||= "reason_over_invoice"
    })

    total = this.round(total)
    if (total > this.owedValue + 0.005) reason ||= "reason_over_loan"
    if (marked === 0) reason ||= "reason_none"

    this.totalTarget.textContent = this.format(total)
    this.remainingTarget.textContent = this.format(Math.max(this.owedValue - total, 0))
    this.totalTarget.classList.toggle("text-danger", total > this.owedValue + 0.005)
    this.submitTarget.disabled = reason !== null
    this.reasonTarget.textContent = reason ? this.textsValue[reason] : ""
    this.reasonTarget.hidden = !reason
  }

  reload(event) {
    const url = new URL(this.reloadUrlValue, window.location.origin)
    url.searchParams.set("paid_on", event.target.value)
    Turbo.visit(url.toString())
  }

  format(value) {
    return `L ${this.money.format(this.round(value))}`
  }

  round(value) {
    return Math.round(value * 100) / 100
  }
}
