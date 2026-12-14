import i18n from "i18next"

import { formatDay, parseDay, toDay } from "./format"

/** A span of days, both included, as the API takes them ("2026-12-01"). */
export interface Range {
  start_date: string
  end_date: string
}

export type Preset = "today" | "thisWeek" | "thisMonth" | "lastMonth" | "thisYear"
export const PRESETS: Preset[] = ["today", "thisWeek", "thisMonth", "lastMonth", "thisYear"]

/** The quick ranges web/ offered; a week starts on Monday. */
export function presetRange(preset: Preset, now = new Date()): Range {
  const y = now.getFullYear()
  const m = now.getMonth()
  switch (preset) {
    case "today":
      return { start_date: toDay(now), end_date: toDay(now) }
    case "thisWeek": {
      const monday = new Date(y, m, now.getDate() - ((now.getDay() + 6) % 7))
      const sunday = new Date(monday.getFullYear(), monday.getMonth(), monday.getDate() + 6)
      return { start_date: toDay(monday), end_date: toDay(sunday) }
    }
    case "thisMonth":
      return { start_date: toDay(new Date(y, m, 1)), end_date: toDay(new Date(y, m + 1, 0)) }
    case "lastMonth":
      return { start_date: toDay(new Date(y, m - 1, 1)), end_date: toDay(new Date(y, m, 0)) }
    case "thisYear":
      return { start_date: toDay(new Date(y, 0, 1)), end_date: toDay(now) }
  }
}

/** The preset a range is, if it is one (to show its name instead of dates). */
export function presetOf(range: Range | null, now = new Date()): Preset | null {
  if (!range) return null
  return PRESETS.find((p) => {
    const r = presetRange(p, now)
    return r.start_date === range.start_date && r.end_date === range.end_date
  }) ?? null
}

/** "Этот месяц", or "1 дек – 15 дек 2026" for a range picked by hand. */
export function rangeLabel(range: Range | null): string {
  if (!range) return i18n.t("dates.custom")
  const preset = presetOf(range)
  if (preset) return i18n.t(`dates.${preset}`)
  const sameYear = parseDay(range.start_date).getFullYear() === parseDay(range.end_date).getFullYear()
  return `${formatDay(range.start_date, { year: !sameYear })} – ${formatDay(range.end_date, { year: true })}`
}
