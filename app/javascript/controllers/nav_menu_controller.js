import { Controller } from "@hotwired/stimulus"

// The menu of a group of a module's bar (shared/_module_nav). The browser
// opens and closes it (popover: outside click, Escape); here it goes under
// its button, inside the screen, and closes if the page moves under it.
export default class extends Controller {
  static targets = ["button", "menu"]

  connect() {
    window.addEventListener("resize", this.close)
    window.addEventListener("scroll", this.scrolled, { capture: true, passive: true })
    document.addEventListener("turbo:before-cache", this.close)
  }

  disconnect() {
    window.removeEventListener("resize", this.close)
    window.removeEventListener("scroll", this.scrolled, { capture: true })
    document.removeEventListener("turbo:before-cache", this.close)
  }

  place(event) {
    if (event.newState !== "open") return

    const button = this.buttonTarget.getBoundingClientRect()
    const edge = document.documentElement.clientWidth - this.menuTarget.offsetWidth - 8
    this.menuTarget.style.top = `${button.bottom + 6}px`
    this.menuTarget.style.left = `${Math.max(8, Math.min(button.left, edge))}px`
    this.placedAt = button
  }

  // Any scroll that leaves the button where it was is somewhere else.
  scrolled = () => {
    if (!this.menuTarget.matches(":popover-open")) return

    const { top, left } = this.buttonTarget.getBoundingClientRect()
    if (Math.abs(top - this.placedAt.top) + Math.abs(left - this.placedAt.left) > 4) this.close()
  }

  close = () => {
    if (this.menuTarget.matches(":popover-open")) this.menuTarget.hidePopover()
  }
}
