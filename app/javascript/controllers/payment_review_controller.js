import { Controller } from "@hotwired/stimulus"

// «Revisar antes de guardar» a payment (client, 2026-12-18: «esa
// confirmación debería decir cómo queda la cuenta después de ese
// movimiento y actualmente»). A valid submit first opens a panel with the
// account's balance now and after, and the balance of what is paid (an
// invoice, a hauler) now and after; «Confirmar» saves it. The server
// still decides.
//
// The amount comes from the amount field when it is in use, otherwise from
// amountSource's data-amount (a total the page computes). With a status
// select, «pending» pays nothing: no panel. With only, only that submit
// button (by name) asks.
export default class extends Controller {
  static targets = ["amount", "amountSource", "account", "status", "dialog", "documentSource",
                    "accountRow", "accountName", "accountNow", "accountAfter", "noAccount",
                    "documentRow", "documentNow", "documentAfter", "amountText"]
  static values = { balances: Object, documentBalance: Number, only: String }

  connect() {
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.confirmed = false
  }

  review(event) {
    if (this.confirmed || event.defaultPrevented) return
    const submitter = event.submitter
    if (this.onlyValue && submitter?.name !== this.onlyValue) return
    if (this.hasStatusTarget && this.statusTarget.value === "pending") return
    const amount = this.amount()
    if (!(amount > 0)) return

    // Nothing else on the form takes it as sent (unsaved-changes): it goes
    // first in data-action.
    event.preventDefault()
    event.stopImmediatePropagation()
    this.submitter = submitter
    this.fill(amount)
    this.dialogTarget.showModal()
  }

  confirm() {
    this.confirmed = true
    this.dialogTarget.close()
    this.element.requestSubmit(this.submitter && this.submitter.form === this.element ? this.submitter : undefined)
  }

  cancel() {
    this.dialogTarget.close()
  }

  amount() {
    if (this.hasAmountTarget && !this.amountTarget.disabled && this.amountTarget.value !== "") return parseFloat(this.amountTarget.value)
    if (this.hasAmountSourceTarget) return parseFloat(this.amountSourceTarget.dataset.amount)
    return NaN
  }

  fill(amount) {
    this.amountTextTarget.textContent = this.format(amount)

    const option = this.hasAccountTarget ? this.accountTarget.selectedOptions[0] : null
    const id = option?.value
    const balance = id ? this.balancesValue[id] : undefined
    this.accountRowTarget.hidden = balance === undefined
    this.noAccountTarget.hidden = balance !== undefined
    if (balance !== undefined) {
      this.accountNameTarget.textContent = option.textContent
      this.accountNowTarget.textContent = this.format(balance)
      this.accountAfterTarget.textContent = this.format(balance - amount)
      this.accountAfterTarget.classList.toggle("text-danger", balance - amount < 0)
    }

    const documentBalance = this.hasDocumentSourceTarget ? parseFloat(this.documentSourceTarget.dataset.amount) : this.documentBalanceValue
    const known = this.hasDocumentRowTarget && !Number.isNaN(documentBalance) && (this.hasDocumentSourceTarget || this.hasDocumentBalanceValue)
    if (this.hasDocumentRowTarget) this.documentRowTarget.hidden = !known
    if (known) {
      this.documentNowTarget.textContent = this.format(documentBalance)
      this.documentAfterTarget.textContent = this.format(Math.max(documentBalance - amount, 0))
    }
  }

  format(value) {
    return `${value < 0 ? "−" : ""}L ${this.money.format(Math.abs(Math.round(value * 100) / 100))}`
  }
}
