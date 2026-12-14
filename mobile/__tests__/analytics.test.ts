/// <reference types="jest" />
import { groupCategories, monthlyAverages, rateTone, savingsRate } from "../lib/analytics"

const item = (over: Partial<Parameters<typeof groupCategories>[0][number]>) => ({
  category_id: 1, category_name: "Еда", category_color: "#ef4444", category_icon: "utensils",
  parent_id: null, parent_name: null, parent_color: null, parent_icon: null, amount: 0, percentage: 0, ...over,
})

describe("groupCategories", () => {
  it("adds subcategories to their parent, and the parent's own operations too", () => {
    const groups = groupCategories([
      item({ category_id: 10, category_name: "Кафе", parent_id: 1, parent_name: "Еда", parent_color: "#ef4444", parent_icon: "utensils", amount: 300 }),
      item({ category_id: 1, amount: 200 }),
      item({ category_id: 2, category_name: "Такси", category_color: "#eab308", category_icon: "car", amount: 500 }),
      item({ category_id: 11, category_name: "Рестораны", parent_id: 1, parent_name: "Еда", amount: 1000 }),
    ], 2000)
    expect(groups.map((g) => [g.name, g.amount, g.percentage])).toEqual([["Еда", 1500, 75], ["Такси", 500, 25]])
    expect(groups[0].subcategories.map((s) => s.category_name)).toEqual(["Рестораны", "Кафе"])
  })

  it("gives no share when there is no total", () => {
    expect(groupCategories([item({ amount: 0 })], 0)[0].percentage).toBe(0)
  })
})

describe("savings", () => {
  it("is the balance as a share of income, one decimal", () => {
    expect(savingsRate({ income: 300000, balance: 75000 })).toBe(25)
    expect(savingsRate({ income: 300000, balance: -10000 })).toBe(-3.3)
    expect(savingsRate({ income: 0, balance: 500 })).toBe(0)
    expect(savingsRate(undefined)).toBe(0)
  })

  it("colours 20 % and up good, below zero bad", () => {
    expect([rateTone(20), rateTone(19.9), rateTone(0), rateTone(-0.1)]).toEqual(["income", "warning", "warning", "expense"])
  })

  it("averages the months shown", () => {
    expect(monthlyAverages([
      { period: "2026-11", label: "Nov", income: 300, expense: 100 },
      { period: "2026-12", label: "Dec", income: 100, expense: 200 },
    ])).toEqual({ income: 200, expense: 150, savings: 50 })
  })
})
