import { Controller } from "@hotwired/stimulus"

// An advance applied to sales by a % of it or an amount (Fernando,
// 2026-11-16 and 2026-11-30; percent-amount fills one from the other):
// each marked row shows what the sale still owes after it. By a %, its
// money is all of what is left of the advance when it takes the rest.
// From an advance ("advance" mode) the amounts together never pass what is
// left of it; from a sale ("sale" mode) they never pass what the sale owes. «Aplicar» stays off while none is marked or
// something passes. The server checks it again.
export default class extends Controller {
  static targets = ["row", "summary", "reason", "submit"]
  static values = { mode: String, free: Number, balance: Number, due: Number, texts: Object }

  connect() {
    this.money = new Intl.NumberFormat("es-HN", { minimumFractionDigits: 2, maximumFractionDigits: 2 })
    this.update()
  }

  rowTargetConnected() {
    if (this.money) this.update()
  }

  update() {
    let percents = 0
    let amounts = 0
    let marked = 0
    let valid = true
    let reason = null

    this.rowTargets.forEach((row) => {
      const box = row.querySelector("input[type=checkbox]")
      const percentInput = row.querySelector("input[name$='[percent]']")
      const amountInput = row.querySelector("input[name$='[amount]']")
      const byInput = row.querySelector("input[name$='[by]']")
      const note = row.querySelector("[data-share-note]")
      const free = parseFloat(row.dataset.free)
      const balance = parseFloat(row.dataset.balance)
      const due = parseFloat(row.dataset.due)
      const advanceAmount = parseFloat(row.dataset.advanceAmount)
      const byAmount = byInput.value === "amount"
      ;[percentInput, amountInput, byInput].forEach((input) => { input.disabled = !box.checked })
      note.classList.remove("text-danger")

      let percent = parseFloat(percentInput.value)
      let amount
      if (byAmount) {
        amount = Math.round(parseFloat(amountInput.value) * 100) / 100
        percent = amount > 0 ? amount * 100 / advanceAmount : NaN
      } else if (percent > 0) {
        const share = percent >= free - 0.00005 ? balance : Math.round(advanceAmount * percent) / 100
        // Over what the sale owes only by the rounding of the %: what it owes (as the server does).
        amount = share > due && share - due <= parseFloat(row.dataset.stepAmount) + 0.0001 ? due : share
        if (box.checked) amountInput.value = amount.toFixed(2)
      }

      if (!box.checked || !(amount > 0)) {
        note.textContent = ""
        if (box.checked) { valid = false; reason ||= "reason_empty" }
        return
      }

      marked++
      percents += percent
      amounts += amount

      if (amount > balance + 0.005 || (!byAmount && percent > free + 0.00005)) {
        note.textContent = this.textsValue.over_free.replace("%{percent}", this.percent(free))
        note.classList.add("text-danger")
        valid = false
        reason ||= "reason_over_free"
      } else if (amount > due + 0.005) {
        note.textContent = this.textsValue.over_due.replace("%{due}", `L ${this.money.format(due)}`)
        note.classList.add("text-danger")
        valid = false
        reason ||= "reason_over_due"
      } else {
        note.textContent = this.textsValue.left.replace("%{amount}", `L ${this.money.format(due - amount)}`)
      }
    })

    if (this.modeValue === "advance") {
      // Together, never over what is left of the advance (in lempiras: the % of each is rounded).
      const over = amounts > this.balanceValue + 0.005
      if (over) { valid = false; reason ||= "reason_over_free" }
      this.summaryTarget.textContent = this.textsValue.summary_advance
        .replace("%{percent}", this.percent(percents)).replace("%{amount}", `L ${this.money.format(amounts)}`)
      this.summaryTarget.classList.toggle("text-danger", over)
    } else {
      if (amounts > this.dueValue + 0.005) { valid = false; reason ||= "reason_over_due" }
      this.summaryTarget.textContent = this.textsValue.summary_sale
        .replace("%{amount}", `L ${this.money.format(amounts)}`).replace("%{due}", `L ${this.money.format(this.dueValue)}`)
      this.summaryTarget.classList.toggle("text-danger", amounts > this.dueValue + 0.005)
    }
    if (marked === 0 && !reason) reason = "reason_none"
    this.submitTarget.disabled = marked === 0 || !valid
    // Why «Aplicar» is off, next to it (Fernando, 2026-11-29: «no me dice por qué»).
    if (this.hasReasonTarget) {
      this.reasonTarget.textContent = reason ? this.textsValue[reason] : ""
      this.reasonTarget.hidden = !reason
    }
  }

  percent(value) {
    return `${(Math.round(value * 10000) / 10000).toLocaleString("en-US", { maximumFractionDigits: 4 })} %`
  }
}
