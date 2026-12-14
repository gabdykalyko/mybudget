import type { components } from "./api/schema"

type CategoryAmount = components["schemas"]["CategoryAmount"]
type PeriodAmount = components["schemas"]["PeriodAmount"]
type Summary = components["schemas"]["Summary"]

export interface CategoryGroup {
  id: string
  name: string
  color: string
  icon: string | null
  amount: number
  /** Share of the total, one decimal. */
  percentage: number
  subcategories: CategoryAmount[]
}

/** web/'s "category breakdown": a subcategory's amount counts towards its
 *  parent, which lists it; biggest first. */
export function groupCategories(data: CategoryAmount[], total: number): CategoryGroup[] {
  const groups = new Map<string, CategoryGroup>()
  for (const item of data) {
    const amount = Number(item.amount)
    if (item.parent_id) {
      const key = `parent-${item.parent_id}`
      const group = groups.get(key) ?? {
        id: key,
        name: item.parent_name ?? item.category_name,
        color: item.parent_color ?? item.category_color,
        icon: item.parent_icon,
        amount: 0,
        percentage: 0,
        subcategories: [],
      }
      group.subcategories.push(item)
      group.amount += amount
      groups.set(key, group)
    } else {
      const key = `parent-${item.category_id}`
      const group = groups.get(key)
      if (group) {
        // The parent's own operations, next to its subcategories'.
        group.amount += amount
        group.name = item.category_name
        group.color = item.category_color
        group.icon = item.category_icon
      } else {
        groups.set(key, {
          id: key, name: item.category_name, color: item.category_color, icon: item.category_icon,
          amount, percentage: 0, subcategories: [],
        })
      }
    }
  }
  const result = [...groups.values()]
  for (const group of result) {
    group.percentage = total > 0 ? Math.round((group.amount / total) * 1000) / 10 : 0
    group.subcategories.sort((a, b) => Number(b.amount) - Number(a.amount))
  }
  return result.sort((a, b) => b.amount - a.amount)
}

/** Savings as a share of income, one decimal: (income − expense + cashback)
 *  / income. 0 when there was no income. */
export function savingsRate(summary: Pick<Summary, "income" | "balance"> | undefined): number {
  if (!summary || !(Number(summary.income) > 0)) return 0
  return Math.round((Number(summary.balance) / Number(summary.income)) * 1000) / 10
}

/** 20 % and more is good, below zero is spending more than comes in. */
export function rateTone(rate: number): "income" | "warning" | "expense" {
  return rate >= 20 ? "income" : rate >= 0 ? "warning" : "expense"
}

/** Average income, expense and savings per month over the months shown. */
export function monthlyAverages(periods: PeriodAmount[]) {
  const n = periods.length || 1
  const income = periods.reduce((sum, p) => sum + Number(p.income), 0) / n
  const expense = periods.reduce((sum, p) => sum + Number(p.expense), 0) / n
  return { income, expense, savings: income - expense }
}
