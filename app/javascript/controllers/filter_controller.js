import { Controller } from "@hotwired/stimulus"

// Narrows a list as you type, and says how many are left.
export default class extends Controller {
  static targets = ["input", "item", "empty", "count"]

  filter() {
    const query = this.inputTarget.value.toLowerCase().trim()

    let visible = 0
    this.itemTargets.forEach(item => {
      const matches = (item.dataset.filterText || "").toLowerCase().includes(query)
      item.hidden = !matches
      if (matches) visible++
    })

    if (this.hasEmptyTarget) this.emptyTarget.hidden = visible > 0
    if (this.hasCountTarget) this.countTarget.textContent = this.#count(visible)
  }

  #count(visible) {
    const total = this.itemTargets.length
    const noun = this.countTarget.dataset.noun + (total === 1 ? "" : "s")
    return visible === total ? `${total} ${noun}` : `${visible} of ${total} ${noun}`
  }
}
