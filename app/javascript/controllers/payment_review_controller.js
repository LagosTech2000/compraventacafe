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
//
// Money coming in (direction "in": a collection, an advance received,
// another income) adds to the account. A transfer also shows the account
// it goes to (toAccount). Without an account field (a sale to collect, a
// coffee payment), the panel still confirms the amount (client,
// 2026-12-21: every important money movement is confirmed).
export default class extends Controller {
  static targets = ["amount", "amountSource", "account", "toAccount", "status", "dialog", "documentSource",
                    "accountRow", "accountName", "accountNow", "accountAfter", "noAccount",
                    "toAccountRow", "toAccountName", "toAccountNow", "toAccountAfter",
                    "documentRow", "documentNow", "documentAfter", "amountText", "amountLabel"]
  static values = { balances: Object, documentBalance: Number, only: String, direction: { type: String, default: "out" } }

  connect() {
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.confirmed = false
  }

  review(event) {
    if (this.confirmed || event.defaultPrevented) return
    const submitter = event.submitter
    if (this.onlyValue && submitter?.name !== this.onlyValue) return
    if (this.movesNoMoney()) return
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

  // A sale left to collect, a purchase on credit (a checked box), a use of
  // the business (a radio marked data-review-skip): no money moves.
  movesNoMoney() {
    return this.statusTargets.some((field) => {
      if (field.type === "checkbox") return field.checked
      if (field.type === "radio") return field.checked && field.dataset.reviewSkip === "true"
      return ["pending", "credit"].includes(field.value)
    })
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
    if (this.hasAmountSourceTarget) return parseFloat(this.amountSourceTarget.dataset.amount ?? this.amountSourceTarget.value)
    return NaN
  }

  fill(amount) {
    this.amountTextTarget.textContent = this.format(amount)

    const incoming = this.directionValue === "in"
    if (this.hasAmountLabelTarget) this.amountLabelTarget.textContent = this.amountLabelTarget.dataset[incoming ? "in" : "out"]
    const shown = this.showAccount(this.hasAccountTarget ? this.accountTarget : null, incoming ? amount : -amount,
                                   this.accountRowTarget, this.accountNameTarget, this.accountNowTarget, this.accountAfterTarget)
    if (this.hasToAccountRowTarget) {
      this.showAccount(this.hasToAccountTarget ? this.toAccountTarget : null, amount,
                       this.toAccountRowTarget, this.toAccountNameTarget, this.toAccountNowTarget, this.toAccountAfterTarget)
    }
    this.noAccountTarget.hidden = shown

    const documentBalance = this.hasDocumentSourceTarget ? parseFloat(this.documentSourceTarget.dataset.amount) : this.documentBalanceValue
    const known = this.hasDocumentRowTarget && !Number.isNaN(documentBalance) && (this.hasDocumentSourceTarget || this.hasDocumentBalanceValue)
    if (this.hasDocumentRowTarget) this.documentRowTarget.hidden = !known
    if (known) {
      this.documentNowTarget.textContent = this.format(documentBalance)
      this.documentAfterTarget.textContent = this.format(Math.max(documentBalance - amount, 0))
    }
  }

  // One account's balance now and after the change; hidden without one.
  showAccount(field, change, row, name, now, after) {
    const option = field && !field.disabled ? (field.selectedOptions ? field.selectedOptions[0] : null) : null
    const balance = option?.value ? this.balancesValue[option.value] : undefined
    row.hidden = balance === undefined
    if (balance === undefined) return false
    name.textContent = option.textContent
    now.textContent = this.format(balance)
    after.textContent = this.format(balance + change)
    after.classList.toggle("text-danger", balance + change < 0)
    return true
  }

  format(value) {
    return `${value < 0 ? "−" : ""}L ${this.money.format(Math.abs(Math.round(value * 100) / 100))}`
  }
}
