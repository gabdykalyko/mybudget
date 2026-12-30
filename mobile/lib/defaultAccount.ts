import type { Account, Transaction } from "./client"

/** The account a new operation starts with, as the site picks it
 *  (TransactionsController#default_account): the one of the latest written
 *  operation that had an account, else the only account, else the cash one. */
export function defaultAccountId(recent: Transaction[] | undefined, accounts: Account[] | undefined): number | null {
  let last: Transaction | undefined
  for (const item of recent ?? []) {
    if (!item.account) continue
    const newer = !last || item.created_at > last.created_at
      || (item.created_at === last.created_at && item.id > last.id)
    if (newer) last = item
  }
  if (last?.account) return last.account.id

  const sorted = [...(accounts ?? [])].sort((a, b) => a.id - b.id)
  const pick = sorted.length === 1 ? sorted[0] : sorted.find((a) => a.account_type === "cash")
  return pick?.id ?? null
}
