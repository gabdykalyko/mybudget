/// <reference types="jest" />
import { appPath } from "../lib/links"
import { formatReminder, parseReminder, REMINDER_HOURS } from "../lib/reminderTime"

describe("appPath", () => {
  it("opens the site's /app screens at the app's own paths", () => {
    expect(appPath("https://budget.hokage.dev/app/transactions")).toBe("/transactions")
    expect(appPath("https://budget.hokage.dev/app/transaction/new?type=income")).toBe("/transaction/new?type=income")
    expect(appPath("https://budget.hokage.dev/app")).toBe("/")
    expect(appPath("https://budget.hokage.dev/app/")).toBe("/")
    expect(appPath("https://budget.hokage.dev/app?lng=kk")).toBe("/?lng=kk")
    expect(appPath("/app/accounts")).toBe("/accounts")
  })

  it("does not take /app out of the middle of a path or off a longer word", () => {
    expect(appPath("https://budget.hokage.dev/apples")).toBe("/apples")
    expect(appPath("/privacy/app")).toBe("/privacy/app")
  })

  it("opens the site's pages at the app's screens for the same thing", () => {
    expect(appPath("https://budget.hokage.dev/dashboard")).toBe("/")
    expect(appPath("https://budget.hokage.dev/transactions?type=income&period=thisMonth")).toBe("/transactions")
    expect(appPath("https://budget.hokage.dev/accounts")).toBe("/accounts")
    expect(appPath("https://budget.hokage.dev/analytics")).toBe("/analytics")
    expect(appPath("https://budget.hokage.dev/budgets")).toBe("/budgets")
    expect(appPath("https://budget.hokage.dev/recurring")).toBe("/recurring")
    expect(appPath("https://budget.hokage.dev/settings")).toBe("/settings")
    expect(appPath("https://budget.hokage.dev/more")).toBe("/settings")
  })

  it("opens a form for one record at its list, and a new operation as a new operation", () => {
    expect(appPath("https://budget.hokage.dev/goals/3/edit")).toBe("/goals")
    expect(appPath("https://budget.hokage.dev/categories/new?parent_id=4")).toBe("/categories")
    expect(appPath("https://budget.hokage.dev/transfers/new")).toBe("/accounts")
    expect(appPath("https://budget.hokage.dev/transactions/12/edit")).toBe("/transactions")
    expect(appPath("https://budget.hokage.dev/transactions/new?type=income")).toBe("/transaction/new?type=income")
  })

  it("reads the site's pages in Kazakh and English the same way", () => {
    expect(appPath("https://budget.hokage.dev/kk/goals")).toBe("/goals")
    expect(appPath("https://budget.hokage.dev/en/transactions/new?type=expense")).toBe("/transaction/new?type=expense")
    expect(appPath("https://budget.hokage.dev/kk/dashboard")).toBe("/")
  })

  it("leaves the app's own links alone", () => {
    expect(appPath("budget://transactions")).toBe("budget://transactions")
    expect(appPath("/settings")).toBe("/settings")
    expect(appPath("/transaction/new?type=income")).toBe("/transaction/new?type=income")
    expect(appPath("/")).toBe("/")
  })
})

describe("reminder time", () => {
  it("reads what Settings stores, and nothing else", () => {
    expect(parseReminder("21:00")).toEqual({ hour: 21, minute: 0 })
    expect(parseReminder("9:05")).toEqual({ hour: 9, minute: 5 })
    expect(parseReminder("off")).toBeNull()
    expect(parseReminder(null)).toBeNull()
    expect(parseReminder("24:00")).toBeNull()
  })

  it("writes every offered time so it reads back the same", () => {
    for (const hour of REMINDER_HOURS) {
      expect(parseReminder(formatReminder({ hour, minute: 0 }))).toEqual({ hour, minute: 0 })
    }
    expect(formatReminder({ hour: 9, minute: 5 })).toBe("09:05")
  })
})
