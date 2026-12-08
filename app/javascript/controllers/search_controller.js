import { Controller } from "@hotwired/stimulus"

// Submits the menu filter form into its Turbo Frame.
// Typing waits for a short pause so the server is not hit on every key press.
export default class extends Controller {
  static values = { delay: { type: Number, default: 300 } }

  disconnect() {
    clearTimeout(this.timeout)
  }

  submitLater() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.submitNow(), this.delayValue)
  }

  submitNow() {
    clearTimeout(this.timeout)
    this.element.requestSubmit()
  }
}
