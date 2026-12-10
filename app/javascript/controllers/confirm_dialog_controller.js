import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// Shows the layout's <dialog> instead of the browser's confirm() for every data-turbo-confirm.
// The form or its submit button may set data-confirm-button to name the confirm button ("Cancel order").
export default class extends Controller {
  static targets = ["message", "confirmButton"]

  connect() {
    this.confirmMethod = (message, form, submitter) => this.ask(message, submitter?.dataset.confirmButton || form?.dataset.confirmButton)
    Turbo.config.forms.confirm = this.confirmMethod
  }

  disconnect() {
    // After a Turbo visit the new page's dialog may already have registered itself.
    if (Turbo.config.forms.confirm === this.confirmMethod) Turbo.config.forms.confirm = undefined
  }

  ask(message, buttonLabel) {
    this.messageTarget.textContent = message
    this.confirmButtonTarget.textContent = buttonLabel || "Confirm"
    this.element.returnValue = ""
    this.element.showModal()

    return new Promise((resolve) => {
      this.element.addEventListener("close", () => resolve(this.element.returnValue === "confirm"), { once: true })
    })
  }

  confirm() {
    this.element.close("confirm")
  }

  dismiss() {
    this.element.close()
  }

  // The dialog has no padding of its own, so a click whose target is the dialog landed on the backdrop.
  closeOnBackdrop(event) {
    if (event.target === this.element) this.dismiss()
  }
}
