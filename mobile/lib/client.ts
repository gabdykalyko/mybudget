import createFetchClient from "openapi-fetch"
import createQueryClient from "openapi-react-query"
import { QueryClient } from "@tanstack/react-query"

import type { components, paths } from "./api/schema"
import { API_BASE } from "./config"
import { authorizeRequest, FETCH_CREDENTIALS, retryAfterStaleCsrf } from "./session"

// The generated API client (STANDARDS §8, docs/decisions.md "The API's
// contract is OpenAPI"): paths and types come from api/swagger/openapi.yaml
// through `npm run openapi` (lib/api/schema.d.ts), so no response type is
// written by hand. Screens read through TanStack Query:
//
//   const { data } = $api.useQuery("get", "/accounts")
//
// The credential is lib/session.ts (the phone's Bearer) or session.web.ts
// (the web's cookie and CSRF token).

export type Schemas = components["schemas"]
export type Account = Schemas["Account"]
export type Category = Schemas["Category"]
export type Subcategory = Schemas["Subcategory"]
export type Transaction = Schemas["Transaction"]
export type User = Schemas["User"]
export type Budget = Schemas["Budget"]
export type Goal = Schemas["Goal"]
export type RecurringTransaction = Schemas["RecurringTransaction"]
export type Kind = Transaction["transaction_type"]

let onUnauthorized: (() => void) | null = null

/** Called when the API says the session is gone (401) on any call. */
export function whenUnauthorized(handler: (() => void) | null) {
  onUnauthorized = handler
}

export const fetchClient = createFetchClient<paths>({ baseUrl: API_BASE, credentials: FETCH_CREDENTIALS })

fetchClient.use({
  onRequest: ({ request }) => authorizeRequest(request),
  onResponse: async ({ request, response }) => {
    if (response.status === 401) onUnauthorized?.()
    return retryAfterStaleCsrf(request, response)
  },
})

export const $api = createQueryClient(fetchClient)

// Data from the server is cached briefly and refetched when a screen comes
// back into view; after a change the screens invalidate what it touched.
export const queryClient = new QueryClient({
  defaultOptions: {
    queries: { staleTime: 30_000, retry: 1 },
  },
})

/** Everything an operation, a transfer or an account change can move:
 *  balances, totals and lists. Cheap enough to refetch together. */
export function invalidateMoney() {
  return queryClient.invalidateQueries({
    predicate: (q) => {
      const path = q.queryKey[1]
      return typeof path === "string" && /^\/(accounts|transactions|transfers|analytics|budgets)/.test(path)
    },
  })
}

/** Refetches every query of one list after it changed ("/goals" also
 *  covers "/goals/{id}"). */
export function invalidateList(path: "/budgets" | "/goals" | "/recurring_transactions") {
  return queryClient.invalidateQueries({
    predicate: (q) => typeof q.queryKey[1] === "string" && q.queryKey[1].startsWith(path),
  })
}

/** The first validation message from an error body, if the API sent one. */
export function errorMessage(error: unknown): string | undefined {
  if (!error || typeof error !== "object") return undefined
  const e = error as { errors?: string[]; error?: string }
  return e.errors?.join(", ") || e.error
}
