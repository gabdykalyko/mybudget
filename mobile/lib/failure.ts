import { errorMessage } from "./client"

/** The request never got an answer. Expo's fetch throws its own FetchError
 *  ("fetch failed: …"), React Native's a TypeError. */
export function isOffline(error: unknown): boolean {
  if (error instanceof TypeError) return true
  return error instanceof Error && error.message.startsWith("fetch failed:")
}

/** What a form says when the server did not take it: that there is no
 *  connection, else the API's own words, else
 *  `fallback`. */
export function failureText(error: unknown, offline: string, fallback: string): string {
  if (isOffline(error)) return offline
  return errorMessage(error) ?? fallback
}
