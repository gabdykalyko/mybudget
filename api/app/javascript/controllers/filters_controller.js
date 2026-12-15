import { Controller } from "@hotwired/stimulus"

// The operations filters apply themselves when one changes: the list (the
// "transactions" frame) and the address change, with only what is set in it.
// "Выбрать период" shows the two dates and waits until both are there.
export default class extends Controller {
  static targets = ["period", "range", "from", "to", "submit"]
  static values = { defaultPeriod: { type: String, default: "all" } }

  connect() {
    this.submitTarget.hidden = true
    this.sync()
  }

  change() {
    if (this.sync()) {
      const from = this.fromTarget.value
      const to = this.toTarget.value
      if (!from || !to || from > to) return
    }
    const query = new URLSearchParams()
    for (const [name, value] of new FormData(this.element)) {
      if (value === "" || (name === "period" && value === this.defaultPeriodValue)) continue
      query.append(name, value)
    }
    const url = query.size ? `${this.element.action}?${query}` : this.element.action
    window.Turbo.visit(url, { frame: this.element.dataset.turboFrame, action: "advance" })
  }

  // Shows the dates for "Выбрать период"; true when it is picked.
  sync() {
    const custom = this.periodTarget.value === "custom"
    this.rangeTarget.hidden = !custom
    this.fromTarget.disabled = !custom
    this.toTarget.disabled = !custom
    return custom
  }
}
