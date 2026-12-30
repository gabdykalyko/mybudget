import type { Option } from "../components/Select"
import type { Budget, Goal } from "./client"

/** The categories a budget can go on: one budget per category, so the ones
 *  that already have a budget are left out, except `keep` (the category of
 *  the budget being changed). */
export function freeCategories(options: Option<number>[], budgets: Budget[], keep?: number): Option<number>[] {
  const taken = new Set(budgets.map((b) => b.category.id))
  return options.filter((o) => !taken.has(o.value) || o.value === keep)
}

/** How a goal's card says where it stands in time. */
export type GoalTime =
  | { kind: "completed" }
  | { kind: "open" }
  | { kind: "overdue"; deadline: string }
  | { kind: "due"; deadline: string; days: number }

export function goalTime(goal: Pick<Goal, "completed" | "deadline" | "days_remaining">): GoalTime {
  if (goal.completed) return { kind: "completed" }
  if (!goal.deadline) return { kind: "open" }
  const days = goal.days_remaining ?? 0
  return days < 0 ? { kind: "overdue", deadline: goal.deadline } : { kind: "due", deadline: goal.deadline, days }
}

/** The share of a budget that is spent, over 100 when it is exceeded. The
 *  API's progress_percentage stops at 100, which contradicted "over by". */
export function usedPercent(budget: Pick<Budget, "amount" | "spent_amount">): number {
  const amount = Number(budget.amount)
  return amount > 0 ? Math.round((Number(budget.spent_amount) / amount) * 100) : 0
}

/** The first day of the month `day` ("2026-12-15") is in: where a new budget starts. */
export function monthStart(day: string): string {
  return `${day.slice(0, 7)}-01`
}
