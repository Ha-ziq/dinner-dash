import { Controller } from "@hotwired/stimulus"

// Opens and closes a menu (mobile nav, account menu, admin sidebar) and keeps aria-expanded in sync.
export default class extends Controller {
  static targets = ["button", "menu"]

  toggle() {
    const isExpanded = this.buttonTarget.getAttribute("aria-expanded") === "true"

    this.buttonTarget.setAttribute("aria-expanded", String(!isExpanded))
    this.menuTarget.classList.toggle("hidden", isExpanded)
  }

  close(event) {
    const focusWasInMenu = this.menuTarget.contains(document.activeElement)

    this.buttonTarget.setAttribute("aria-expanded", "false")
    this.menuTarget.classList.add("hidden")

    // Escape would otherwise leave keyboard focus on a link that is now hidden.
    // On desktop the mobile menu button is not shown, so focus() does nothing there.
    if (event?.type === "keydown" && focusWasInMenu) this.buttonTarget.focus()
  }

  closeOnClickOutside(event) {
    if (!this.element.contains(event.target)) this.close()
  }
}
