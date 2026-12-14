/// <reference types="jest" />
import { presetOf, presetRange } from "../lib/dates"

jest.mock("expo-secure-store", () => ({ getItem: () => null, setItemAsync: async () => {} }))
jest.mock("expo-localization", () => ({ getLocales: () => [{ languageCode: "ru" }] }))

// Wednesday, 16 December 2026.
const now = new Date(2026, 11, 16)

describe("presetRange", () => {
  it("covers the days web/'s quick ranges did, the week from Monday", () => {
    expect(presetRange("today", now)).toEqual({ start_date: "2026-12-16", end_date: "2026-12-16" })
    expect(presetRange("thisWeek", now)).toEqual({ start_date: "2026-12-14", end_date: "2026-12-20" })
    expect(presetRange("thisMonth", now)).toEqual({ start_date: "2026-12-01", end_date: "2026-12-31" })
    expect(presetRange("lastMonth", now)).toEqual({ start_date: "2026-11-01", end_date: "2026-11-30" })
    expect(presetRange("thisYear", now)).toEqual({ start_date: "2026-01-01", end_date: "2026-12-16" })
  })

  it("starts a Sunday's week on the Monday before", () => {
    expect(presetRange("thisWeek", new Date(2026, 11, 20)).start_date).toBe("2026-12-14")
  })

  it("crosses the year for last month in January", () => {
    expect(presetRange("lastMonth", new Date(2027, 0, 10))).toEqual({ start_date: "2026-12-01", end_date: "2026-12-31" })
  })

  it("recognises a range that is a preset", () => {
    expect(presetOf(presetRange("thisMonth", now), now)).toBe("thisMonth")
    expect(presetOf({ start_date: "2026-12-02", end_date: "2026-12-05" }, now)).toBeNull()
  })
})
