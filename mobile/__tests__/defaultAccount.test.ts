import type { Account, Transaction } from "../lib/client"
import { defaultAccountId } from "../lib/defaultAccount"

const account = (id: number, account_type = "card") => ({ id, account_type }) as Account
const operation = (id: number, created_at: string, accountId: number | null) =>
  ({ id, created_at, account: accountId ? { id: accountId } : null }) as unknown as Transaction

it("takes the account of the operation written last, not the one dated last", () => {
  const recent = [
    operation(1, "2026-12-01T10:00:00Z", 1),
    operation(3, "2026-12-03T10:00:00Z", null),
    operation(2, "2026-12-02T10:00:00Z", 2),
  ]
  expect(defaultAccountId(recent, [account(1), account(2)])).toBe(2)
})

it("falls back to the only account, then to the cash one, then to none", () => {
  expect(defaultAccountId([], [account(5)])).toBe(5)
  expect(defaultAccountId([], [account(9, "cash"), account(2), account(4, "cash")])).toBe(4)
  expect(defaultAccountId([], [account(1), account(2)])).toBeNull()
  expect(defaultAccountId(undefined, undefined)).toBeNull()
})
