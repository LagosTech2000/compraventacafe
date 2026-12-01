import { Controller } from "@hotwired/stimulus"

// Ticks the rules of a new password (shared/_password_rules) while it is
// typed: length, uppercase, lowercase, number and symbol, the same as
// PasswordPolicy on the server.
export default class extends Controller {
  static targets = ["rule", "state"]
  static values = { field: String, min: Number, done: String, missing: String }

  connect() {
    this.input = document.getElementById(this.fieldValue)
    if (!this.input) return
    this.check = this.check.bind(this)
    this.input.addEventListener("input", this.check)
    this.check()
  }

  disconnect() {
    this.input?.removeEventListener("input", this.check)
  }

  check() {
    const value = this.input.value
    const passed = {
      length: [...value].length >= this.minValue,
      uppercase: /\p{Lu}/u.test(value),
      lowercase: /\p{Ll}/u.test(value),
      digit: /\d/.test(value),
      symbol: /[^\p{L}\d]/u.test(value)
    }
    this.ruleTargets.forEach((rule, index) => {
      const ok = passed[rule.dataset.rule]
      rule.classList.toggle("text-ink-muted", !ok)
      rule.classList.toggle("text-success", ok)
      rule.dataset.passed = ok
      rule.querySelector(".password-rule-mark").textContent = ok ? "✓" : "○"
      this.stateTargets[index].textContent = ok ? this.doneValue : this.missingValue
    })
  }
}
