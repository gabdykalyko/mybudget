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
    expect(appPath("/transactions/app")).toBe("/transactions/app")
  })

  it("leaves the app's own links alone", () => {
    expect(appPath("budget://transactions")).toBe("budget://transactions")
    expect(appPath("/settings")).toBe("/settings")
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
