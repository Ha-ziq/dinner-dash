import { Controller } from "@hotwired/stimulus"

// Checkout: shows the address fields only for delivery and swaps the fee and total in the summary.
// The amounts come from the server already formatted. The server works them out again on submit.
export default class extends Controller {
  static targets = ["choice", "address", "fee", "total"]
  static values = { deliveryFee: String, deliveryTotal: String, pickupFee: String, pickupTotal: String }

  connect() {
    this.update()
  }

  update() {
    const pickup = this.selectedValue === "pickup"

    // A disabled fieldset is not sent with the form, so a pickup order carries no address.
    this.addressTarget.hidden = pickup
    this.addressTarget.disabled = pickup
    this.feeTargets.forEach((element) => {
      element.textContent = pickup ? this.pickupFeeValue : this.deliveryFeeValue
    })
    this.totalTargets.forEach((element) => {
      element.textContent = pickup ? this.pickupTotalValue : this.deliveryTotalValue
    })
  }

  get selectedValue() {
    return this.choiceTargets.find((choice) => choice.checked)?.value
  }
}
