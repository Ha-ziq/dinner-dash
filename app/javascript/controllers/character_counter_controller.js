import { Controller } from "@hotwired/stimulus"

// Shows how many characters a text field holds out of its maxlength, for example "42 / 300".
export default class extends Controller {
  static targets = ["input", "output"]

  connect() {
    this.update()
  }

  update() {
    this.outputTarget.textContent = `${this.inputTarget.value.length} / ${this.inputTarget.maxLength}`
  }
}
