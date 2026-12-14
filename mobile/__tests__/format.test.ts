/// <reference types="jest" />
import i18n from "../lib/i18n"
import { cleanAmount } from "../components/Field"
import { formatDay, formatMoney, parseDay, toDay } from "../lib/format"

jest.mock("expo-secure-store", () => ({ getItem: () => null, setItemAsync: async () => {} }))
jest.mock("expo-localization", () => ({ getLocales: () => [{ languageCode: "ru" }] }))

// formatMoney puts a no-break space between groups and before the sign.
const nb = (s: string) => s.replace(/ /g, "\u00a0")

describe("formatMoney", () => {
  it("groups whole tenge with a no-break space and adds the sign", () => {
    expect(formatMoney(1234567.5)).toBe(nb("1 234 568 ₸"))
    expect(formatMoney(-2500)).toBe(nb("−2 500 ₸"))
    expect(formatMoney(2500, { sign: true })).toBe(nb("+2 500 ₸"))
    expect(formatMoney(0, { sign: true })).toBe(nb("0 ₸"))
  })
})

describe("days", () => {
  it("round-trips the API's dates in the local calendar", () => {
    expect(toDay(parseDay("2026-12-15"))).toBe("2026-12-15")
  })

  it("names the month in the app's language", async () => {
    await i18n.changeLanguage("ru")
    expect(formatDay("2026-12-15")).toBe("15 дек")
    await i18n.changeLanguage("kk")
    expect(formatDay("2026-12-15")).toBe("15 жел")
    await i18n.changeLanguage("en")
    expect(formatDay("2026-12-15", { year: true })).toBe("Dec 15 2026")
  })
})

describe("cleanAmount", () => {
  it("keeps digits and one decimal point, a comma counting as one", () => {
    expect(cleanAmount("12,5")).toBe("12.5")
    expect(cleanAmount("1 000.999")).toBe("1000.99")
    expect(cleanAmount("abc")).toBe("")
  })
})
