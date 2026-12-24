import { Controller } from "@hotwired/stimulus"

// Shows the fields that belong to the chosen radio. Without radios (an edit form) the server's choice stands.
export default class extends Controller {
  static targets = ["radio", "fields"]

  connect() {
    this.toggle()
  }

  toggle() {
    if (!this.hasRadioTarget) return

    const selected = this.radioTargets.find(radio => radio.checked)?.value
    this.fieldsTargets.forEach(fields => fields.hidden = fields.dataset.value !== selected)
  }
}
