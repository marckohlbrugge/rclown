import { Controller } from "@hotwired/stimulus"

// A toast: stays 5 seconds, longer while the pointer or focus is on it.
export default class extends Controller {
  connect() {
    this.element.addEventListener("pointerenter", this.hold)
    this.element.addEventListener("pointerleave", this.release)
    this.element.addEventListener("focusin", this.hold)
    this.element.addEventListener("focusout", this.release)
    this.release()
  }

  disconnect() {
    this.hold()
  }

  hold = () => clearTimeout(this.timer)

  release = () => {
    this.hold()
    this.timer = setTimeout(() => this.dismiss(), 5000)
  }

  dismiss() {
    this.hold()
    this.element.addEventListener("transitionend", () => this.element.remove(), { once: true })
    this.element.dataset.leaving = ""
  }
}
