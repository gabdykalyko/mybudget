import { API_BASE } from "./config"
import type { components } from "./api/schema"

// How the web build is signed in: the Rails session cookie, httpOnly and
// SameSite=Lax, which no script on the page can read — so there is no token
// here at all, and nothing in localStorage. Changes carry the session's CSRF
// token (X-CSRF-Token). The phone app's Bearer token is in session.ts; these
// two files are the only place the clients differ.

type Poll = components["schemas"]["TelegramPoll"]

let csrfToken: string | null = null
let csrfRequest: Promise<string> | null = null

async function currentCsrf(): Promise<string> {
  if (csrfToken) return csrfToken
  csrfRequest ??= fetch(`${API_BASE}/auth/csrf`, { credentials: "include", headers: { Accept: "application/json" } })
    .then((res) => res.json())
    .then((body: { csrf_token: string }) => {
      csrfToken = body.csrf_token
      return csrfToken
    })
    .finally(() => { csrfRequest = null })
  return csrfRequest
}

const SAFE_METHODS = ["GET", "HEAD", "OPTIONS"]

/** fetch's credentials: the session cookie goes with every call. */
export const FETCH_CREDENTIALS: RequestCredentials = "include"

// A copy of each change before it is sent, for the one retry below.
const copies = new WeakMap<Request, Request>()

/** Adds the CSRF token to a request of the generated client that changes state. */
export async function authorizeRequest(request: Request): Promise<Request> {
  if (!SAFE_METHODS.includes(request.method.toUpperCase())) {
    request.headers.set("X-CSRF-Token", await currentCsrf())
    copies.set(request, request.clone())
  }
  return request
}

/** A change refused only because the CSRF token went stale (the session was
 *  replaced in another tab): fetch a fresh one and send the change again, once. */
export async function retryAfterStaleCsrf(request: Request, response: Response): Promise<Response | undefined> {
  if (response.status !== 422) return undefined
  const copy = copies.get(request)
  if (!copy) return undefined
  const body = await response.clone().json().catch(() => null) as { code?: string } | null
  if (body?.code !== "invalid_csrf") return undefined
  csrfToken = null
  copy.headers.set("X-CSRF-Token", await currentCsrf())
  return fetch(copy)
}

/** The cookie cannot be read from here, so only the API can say: ask it. */
export async function mayBeSignedIn(): Promise<boolean> {
  return true
}

/** One poll of a Telegram sign-in: POST /auth/telegram/:token/session. On
 *  "confirmed" the API has set the session cookie and hands over the new
 *  session's CSRF token. */
export async function pollSignIn(token: string, secret: string): Promise<Poll> {
  const send = async () => fetch(`${API_BASE}/auth/telegram/${token}/session`, {
    method: "POST",
    credentials: "include",
    headers: { "X-Login-Secret": secret, "X-CSRF-Token": await currentCsrf(), Accept: "application/json" },
  })
  let res = await send()
  if (res.status === 422) {
    csrfToken = null
    res = await send()
  }
  if (res.status === 429) return { status: "pending" }
  const body = (await res.json()) as Poll
  if (body.status === "confirmed") csrfToken = body.csrf_token ?? null
  return body
}

/** The API has ended the session (sign-out, account deleted, 401). */
export async function forgetSession(): Promise<void> {
  csrfToken = null
}
