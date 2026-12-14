import { DataIcon, accountTypeIcon } from "../components/DataIcon"
import type { Option } from "../components/Select"
import type { Account, Category } from "./client"
import { formatMoney } from "./format"

/** Categories for a picker: each top-level one, then its subcategories
 *  indented under it (web/ grouped them the same way). */
export function categoryOptions(categories: Category[] | undefined): Option<number>[] {
  return (categories ?? []).flatMap((parent) => [
    { value: parent.id, label: parent.name, icon: <DataIcon name={parent.icon} color={parent.color} size={28} /> },
    ...(parent.subcategories ?? []).map((sub) => ({
      value: sub.id,
      label: sub.name,
      nested: true,
      icon: <DataIcon name={sub.icon} color={sub.color} size={28} />,
    })),
  ])
}

/** Accounts for a picker, with what is on each. */
export function accountOptions(accounts: Account[] | undefined): Option<number>[] {
  return (accounts ?? []).map((account) => ({
    value: account.id,
    label: account.name,
    hint: formatMoney(Number(account.balance)),
    icon: <DataIcon icon={accountTypeIcon(account.account_type)} color={account.color} size={28} />,
  }))
}
