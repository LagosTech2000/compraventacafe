import { Controller } from "@hotwired/stimulus"

// The notice of what a retention receipt would print blank: after filling
// it in the window on top («retention:completed»), it says what is still
// empty, or goes away. What is typed in the form below stays.
export default class extends Controller {
  static targets = ["fields"]

  update({ detail: { missing } }) {
    if (missing) this.fieldsTarget.textContent = missing
    else this.element.remove()
  }
}
