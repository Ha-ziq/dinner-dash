import { Controller } from "@hotwired/stimulus"

// Quantity stepper for a cart line: minus, number field, plus.
// It waits for a short pause so several quick clicks send one request.
// The server still checks the quantity; this only keeps the field in range.
export default class extends Controller {
  static targets = ["input"]
  static values = { delay: { type: Number, default: 400 } }

  disconnect() {
    clearTimeout(this.timeout)
  }

  decrement() {
    this.step(-1)
  }

  increment() {
    this.step(1)
  }

  step(change) {
    const current = this.clamp(parseInt(this.inputTarget.value, 10) || 0)
    const next = this.clamp(current + change)
    if (next === current && String(next) === this.inputTarget.value) return

    this.inputTarget.value = next
    this.submitLater()
  }

  submitLater() {
    clearTimeout(this.timeout)
    this.timeout = setTimeout(() => this.submit(), this.delayValue)
  }

  submit() {
    // An empty field means the customer is still typing a new number.
    if (this.inputTarget.value.trim() === "") return

    this.inputTarget.value = this.clamp(parseInt(this.inputTarget.value, 10) || 0)
    this.element.requestSubmit()
  }

  clamp(value) {
    const min = Number(this.inputTarget.min)
    const max = Number(this.inputTarget.max)
    return Math.min(Math.max(value, min), max)
  }
}
