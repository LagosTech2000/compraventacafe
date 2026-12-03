import { Controller } from "@hotwired/stimulus"
import { cable } from "@hotwired/turbo-rails"

// The Asistente de IA (layouts/_assistant): the floating button opens and
// hides the panel; questions go with the screen they are asked from; the
// answer fills as its text arrives over AssistantChannel, and the server
// sends the finished answer to put in its place.
//
// The panel is data-turbo-permanent, so this controller disconnects and
// connects again on every visit: one subscription is kept for the page's
// whole life, outside the controller.
let subscription = null
let current = null

function subscribe() {
  if (subscription) return
  subscription = cable.subscribeTo({ channel: "AssistantChannel" }, {
    received(data) { current?.received(data) }
  })
}

export default class extends Controller {
  static targets = ["panel", "fab", "credits", "messages", "intro", "where", "form", "input", "screen", "modelForm"]
  static values = { sonnetConfirm: String, where: String }

  connect() {
    current = this
    subscribe()
    this.keydown = (event) => { if (event.key === "Escape" && !this.panelTarget.hidden) this.close() }
    document.addEventListener("keydown", this.keydown)
  }

  disconnect() {
    document.removeEventListener("keydown", this.keydown)
    if (current === this) current = null
  }

  toggle() {
    this.panelTarget.hidden ? this.open() : this.close()
  }

  open() {
    this.panelTarget.hidden = false
    this.fabTarget.setAttribute("aria-expanded", "true")
    this.showWhere()
    this.scrollToEnd()
    if (this.hasInputTarget) this.inputTarget.focus()
  }

  // ✕ only hides the panel: the conversation stays.
  close() {
    this.panelTarget.hidden = true
    this.fabTarget.setAttribute("aria-expanded", "false")
    this.fabTarget.focus()
  }

  // A new body (first load, or a new conversation) shows where the user is.
  inputTargetConnected() {
    this.showWhere()
    this.scrollToEnd()
  }

  // Enter sends; Shift+Enter makes a new line.
  submitOnEnter(event) {
    if (event.key !== "Enter" || event.shiftKey || event.isComposing) return
    event.preventDefault()
    this.formTarget.requestSubmit()
  }

  ask(event) {
    if (this.inputTarget.value.trim() === "") {
      event.preventDefault()
      return
    }
    this.fillScreen()
  }

  asked(event) {
    if (!event.detail.success) return
    this.inputTarget.value = ""
    this.scrollToEnd()
  }

  report() {
    this.fillScreen()
  }

  // Sent: the form closes so the conversation shows again.
  reported(event) {
    if (!event.detail.success) return
    const form = event.target
    form.reset()
    form.closest("details")?.removeAttribute("open")
  }

  // Sonnet costs much more: it is used only after the user says yes.
  changeModel(event) {
    const select = event.target
    if (select.value === "sonnet" && !confirm(this.sonnetConfirmValue)) {
      select.value = select.dataset.previous
      return
    }
    select.dataset.previous = select.value
    this.modelFormTarget.requestSubmit()
  }

  received(data) {
    if (data.type === "delta") this.appendText(data)
    if (data.type === "done") this.finish(data)
    if (data.type === "report") {
      const box = document.getElementById("assistant-report")
      if (box) box.innerHTML = data.html
    }
  }

  // Private

  appendText({ id, text }) {
    const box = this.element.querySelector(`[data-assistant-message="${id}"] [data-assistant-text]`)
    if (!box) return
    box.classList.remove("assistant-typing")
    box.classList.add("whitespace-pre-line")
    box.append(document.createTextNode(text))
    this.scrollToEnd()
  }

  finish({ id, html, spent }) {
    const message = this.element.querySelector(`[data-assistant-message="${id}"]`)
    if (message) {
      message.outerHTML = html
    } else if (this.hasMessagesTarget) {
      this.messagesTarget.insertAdjacentHTML("beforeend", html)
    }
    if (spent && this.hasCreditsTarget) {
      this.creditsTarget.title = spent
      this.creditsTarget.setAttribute("aria-label", spent)
    }
    this.scrollToEnd()
  }

  fillScreen() {
    const screen = document.querySelector("meta[name='assistant-screen']")?.content || ""
    this.screenTargets.forEach((field) => { field.value = screen })
  }

  showWhere() {
    if (!this.hasWhereTarget) return
    const title = document.title.split(" · ")[0]
    this.whereTarget.textContent = title ? `${this.whereValue} ${title}` : ""
  }

  scrollToEnd() {
    if (this.hasMessagesTarget) this.messagesTarget.scrollTop = this.messagesTarget.scrollHeight
  }
}
