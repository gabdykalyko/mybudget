import { Controller } from "@hotwired/stimulus"

// «Войти через Telegram» on the site (STANDARDS §2), against the API's
// endpoints the app uses too:
//   1. a token (goes into the t.me link) and a secret (stays here) from the
//      browser's secure generator; POST /api/v1/auth/telegram starts it;
//   2. the page shows the two-digit code the API answered with; Telegram
//      opens and the bot asks the person to press that code (number
//      matching: a forwarded link alone cannot sign anyone in);
//   3. every 2 s POST /api/v1/auth/telegram/:token/session with the secret and
//      this page's CSRF token; the first poll after the right code signs this
//      browser in with the session cookie, which no script can read.
// Then the page goes where the person was headed.
const ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
const POLL_MS = 2000

function randomToken(length) {
  const bytes = crypto.getRandomValues(new Uint8Array(length))
  return Array.from(bytes, (b) => ALPHABET[b & 63]).join("")
}

export default class extends Controller {
  static targets = ["idle", "waiting", "done", "outcome", "code"]
  static values = { startUrl: String, pollUrl: String, csrfUrl: String, doneUrl: String }

  disconnect() {
    this.stop()
  }

  async start() {
    this.stop()
    this.showOutcome(null)
    // A browser lets a page open a tab only inside the click: open it empty
    // now and point it at Telegram once the API has the sign-in.
    const tab = window.open("", "_blank")
    const token = randomToken(32)
    const secret = randomToken(43)
    this.show("waiting")
    let response
    try {
      response = await fetch(this.startUrlValue, {
        method: "POST",
        credentials: "same-origin",
        headers: { "Content-Type": "application/json", Accept: "application/json" },
        // The page's language names what someone new starts with.
        body: JSON.stringify({ token, secret, locale: document.documentElement.lang }),
      })
    } catch {
      response = null
    }
    if (!response?.ok) {
      tab?.close()
      return this.finish(response?.status === 503 ? "unavailable" : "failed")
    }
    const { url, code } = await response.json()
    this.codeTarget.textContent = code
    this.url = url
    if (tab && !tab.closed) tab.location.href = url
    else window.open(url, "_blank", "noopener")
    this.session = { token, secret }
    this.schedule()
  }

  reopen() {
    if (this.url) window.open(this.url, "_blank", "noopener")
  }

  cancel() {
    this.stop()
    this.show("idle")
  }

  schedule() {
    this.timer = setTimeout(() => this.poll(), POLL_MS)
  }

  stop() {
    clearTimeout(this.timer)
    this.session = null
  }

  async poll() {
    const session = this.session
    if (!session) return
    let answer
    try {
      answer = await this.ask(session)
    } catch {
      answer = { status: "pending" } // a dropped request is not a verdict: ask again
    }
    if (this.session !== session) return // cancelled or restarted meanwhile
    if (answer.status === "confirmed") {
      this.stop()
      this.show("done")
      // A new session: a full load, so the page gets its new CSRF token.
      window.location.assign(this.doneUrlValue)
    } else if (answer.status === "rejected" || answer.status === "expired") {
      this.finish(answer.status)
    } else {
      this.schedule()
    }
  }

  async ask({ token, secret }) {
    const send = (csrf) => fetch(this.pollUrlValue.replace("TOKEN", encodeURIComponent(token)), {
      method: "POST",
      credentials: "same-origin",
      headers: { "X-Login-Secret": secret, "X-CSRF-Token": csrf, Accept: "application/json" },
    })
    let response = await send(this.csrfToken())
    if (response.status === 422) {
      // The session was replaced in another tab: a fresh token, once.
      const fresh = await fetch(this.csrfUrlValue, { credentials: "same-origin", headers: { Accept: "application/json" } })
      const { csrf_token: csrf } = await fresh.json()
      document.querySelector('meta[name="csrf-token"]')?.setAttribute("content", csrf)
      response = await send(csrf)
    }
    if (response.status === 429) return { status: "pending" }
    return response.json()
  }

  csrfToken() {
    return document.querySelector('meta[name="csrf-token"]')?.content ?? ""
  }

  finish(outcome) {
    this.stop()
    this.show("idle")
    this.showOutcome(outcome)
  }

  show(state) {
    for (const name of ["idle", "waiting", "done"]) this[`${name}Target`].hidden = name !== state
  }

  showOutcome(outcome) {
    for (const el of this.outcomeTargets) el.hidden = el.dataset.outcome !== outcome
  }
}
