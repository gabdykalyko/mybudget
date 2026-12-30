import { errorMessage } from "./client"

/** What a form says when the server did not take it: that there is no
 *  connection (fetch throws a TypeError then), else the API's own words, else
 *  `fallback`. */
export function failureText(error: unknown, offline: string, fallback: string): string {
  if (error instanceof TypeError) return offline
  return errorMessage(error) ?? fallback
}
