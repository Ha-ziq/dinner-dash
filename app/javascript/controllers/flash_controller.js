import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { dismissAfter: Number }

  connect() {
    if (this.dismissAfterValue > 0) {
      this.timeout = window.setTimeout(() => this.dismiss(), this.dismissAfterValue)
    }
  }

  disconnect() {
    window.clearTimeout(this.timeout)
  }

  dismiss() {
    this.element.remove()
  }
}
