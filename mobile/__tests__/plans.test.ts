import type { Budget } from "../lib/client"
import { freeCategories, goalTime, monthStart, usedPercent } from "../lib/plans"

const option = (value: number) => ({ value, label: `c${value}` })
const budgetOn = (categoryId: number) =>
  ({ category: { id: categoryId, name: "", color: "#000000", icon: "circle" } }) as Budget

describe("freeCategories", () => {
  it("leaves out categories that already have a budget", () => {
    const free = freeCategories([option(1), option(2), option(3)], [budgetOn(2)])
    expect(free.map((o) => o.value)).toEqual([1, 3])
  })

  it("keeps the category of the budget being changed", () => {
    const free = freeCategories([option(1), option(2)], [budgetOn(1), budgetOn(2)], 2)
    expect(free.map((o) => o.value)).toEqual([2])
  })
})

describe("goalTime", () => {
  it("says a reached goal is reached, whatever its deadline", () => {
    expect(goalTime({ completed: true, deadline: "2020-01-01", days_remaining: -100 })).toEqual({ kind: "completed" })
  })

  it("has no time for a goal without a deadline", () => {
    expect(goalTime({ completed: false, deadline: null, days_remaining: null })).toEqual({ kind: "open" })
  })

  it("counts the days left, today included as zero", () => {
    expect(goalTime({ completed: false, deadline: "2026-12-15", days_remaining: 0 })).toEqual({ kind: "due", deadline: "2026-12-15", days: 0 })
  })

  it("says the deadline has passed", () => {
    expect(goalTime({ completed: false, deadline: "2026-12-01", days_remaining: -14 })).toEqual({ kind: "overdue", deadline: "2026-12-01" })
  })
})

describe("monthStart", () => {
  it("is the first of the month", () => {
    expect(monthStart("2026-12-15")).toBe("2026-12-01")
  })
})

describe("usedPercent", () => {
  it("goes over 100 when the budget is exceeded", () => {
    expect(usedPercent({ amount: 30_000, spent_amount: 40_572 })).toBe(135)
    expect(usedPercent({ amount: 30_000, spent_amount: 15_000 })).toBe(50)
    expect(usedPercent({ amount: 0, spent_amount: 10 })).toBe(0)
  })
})
