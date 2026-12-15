import { Controller } from "@hotwired/stimulus"

// A flash message goes by itself, like the app's toast.
export default class extends Controller {
  connect() {
    this.timer = setTimeout(() => this.element.remove(), 4000)
  }

  disconnect() {
    clearTimeout(this.timer)
  }
}
