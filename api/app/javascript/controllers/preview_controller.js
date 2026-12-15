import { Controller } from "@hotwired/stimulus"

// The category's look as it is picked: its icon in its colour, its name.
// Nothing to show (an account's form) is fine.
export default class extends Controller {
  static targets = ["badge", "name"]

  color(event) {
    if (!this.hasBadgeTarget) return
    const color = event.target.value
    const circle = this.badgeTarget.firstElementChild
    circle.classList.remove("bg-surface2", "text-muted")
    circle.style.color = color
    circle.style.backgroundColor = `${color}29`
  }

  icon(event) {
    if (!this.hasBadgeTarget) return
    const svg = event.target.closest("label")?.querySelector("svg")
    const current = this.badgeTarget.querySelector("svg")
    if (!svg || !current) return
    const copy = svg.cloneNode(true)
    copy.setAttribute("width", current.getAttribute("width"))
    copy.setAttribute("height", current.getAttribute("height"))
    current.replaceWith(copy)
  }

  name(event) {
    if (!this.hasNameTarget) return
    this.nameTarget.textContent = event.target.value.trim() || this.nameTarget.dataset.placeholder
  }
}
