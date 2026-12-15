import { Controller } from "@hotwired/stimulus"

// Expense or income: the categories of that type, and cashback for an
// expense. What is hidden is disabled too, so it is not sent.
export default class extends Controller {
  static targets = ["kind"]

  switch(event) {
    const kind = event.target.value
    for (const element of this.kindTargets) {
      const on = element.dataset.kind === kind
      element.hidden = !on
      for (const input of element.querySelectorAll("input, select")) input.disabled = !on
    }
  }
}
