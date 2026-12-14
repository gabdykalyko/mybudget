import * as SecureStore from "expo-secure-store"

import { API_BASE } from "./config"
import type { components } from "./api/schema"

// How the phone app is signed in: a JWT in expo-secure-store, sent as Bearer.
// The web build is signed in by the Rails session cookie instead and never
// sees a token (session.web.ts). This file and that one are the only place
// the two differ (docs/decisions.md, "The web signs in with a cookie, the
// phone with a token").

type Poll = components["schemas"]["TelegramPoll"]

const TOKEN_KEY = "budget.token"

let memoToken: string | null = null

// Read once, as soon as this module loads, and every request waits for it:
// screens mount and fetch before the auth provider's effect runs.
const storedTokenRead: Promise<void> = SecureStore.getItemAsync(TOKEN_KEY)
  .then((token) => { memoToken = memoToken ?? token })
  .catch(() => {})

async function setToken(token: string | null) {
  memoToken = token
  if (token) await SecureStore.setItemAsync(TOKEN_KEY, token)
  else await SecureStore.deleteItemAsync(TOKEN_KEY)
}

/** fetch's credentials: the phone sends its token, never a cookie. */
export const FETCH_CREDENTIALS: RequestCredentials = "omit"

/** Adds the Bearer token to a request of the generated client. */
export async function authorizeRequest(request: Request): Promise<Request> {
  await storedTokenRead
  if (memoToken) request.headers.set("Authorization", `Bearer ${memoToken}`)
  return request
}

/** A change refused only because of a stale CSRF token: never, with Bearer. */
export async function retryAfterStaleCsrf(_request: Request, _response: Response): Promise<Response | undefined> {
  return undefined
}

/** Whether asking the API who we are can succeed: only with a stored token. */
export async function mayBeSignedIn(): Promise<boolean> {
  await storedTokenRead
  return memoToken !== null
}

/** One poll of a Telegram sign-in: GET /auth/telegram/:token. On "confirmed"
 *  the JWT is kept here and the answer carries the user. */
export async function pollSignIn(token: string, secret: string): Promise<Poll> {
  const res = await fetch(`${API_BASE}/auth/telegram/${token}`, {
    headers: { "X-Login-Secret": secret, Accept: "application/json" },
    credentials: FETCH_CREDENTIALS,
  })
  if (res.status === 429) return { status: "pending" }
  const body = (await res.json()) as Poll
  if (body.status === "confirmed") {
    if (!body.token) throw new Error("No token in the sign-in answer")
    await setToken(body.token)
  }
  return body
}

/** Forgets the session on this device. */
export async function forgetSession(): Promise<void> {
  await setToken(null)
}
