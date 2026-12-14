import i18n from "i18next"

// Amounts and dates the same way on every platform and in every language:
// Hermes and the browsers disagree on Intl for kk, so grouping and month
// names are done here (month names come from the translations).

const NBSP = " "

/** 1234567.5 → "1 234 568 ₸" (whole tenge, as web/ showed them). */
export function formatMoney(amount: number, { sign = false }: { sign?: boolean } = {}): string {
  const rounded = Math.round(Math.abs(amount))
  const grouped = String(rounded).replace(/\B(?=(\d{3})+(?!\d))/g, NBSP)
  const prefix = amount < 0 && rounded > 0 ? "−" : sign && rounded > 0 ? "+" : ""
  return `${prefix}${grouped}${NBSP}₸`
}

/** 1234567 → "1,2 млн"-style short form for chart axes: "1.2M" / "850K". */
export function formatCompact(amount: number): string {
  const abs = Math.abs(amount)
  if (abs >= 1_000_000) return `${(amount / 1_000_000).toFixed(abs >= 10_000_000 ? 0 : 1)}M`
  if (abs >= 1_000) return `${Math.round(amount / 1_000)}K`
  return String(Math.round(amount))
}

/** A date as the API sends it ("2026-12-15") → a Date at local midnight. */
export function parseDay(iso: string): Date {
  const [y, m, d] = iso.split("-").map(Number)
  return new Date(y, (m || 1) - 1, d || 1)
}

/** A Date → "2026-12-15" in the person's own calendar (not UTC). */
export function toDay(date: Date): string {
  const m = String(date.getMonth() + 1).padStart(2, "0")
  const d = String(date.getDate()).padStart(2, "0")
  return `${date.getFullYear()}-${m}-${d}`
}

export function today(): string {
  return toDay(new Date())
}

function months(form: "short" | "long" | "genitive"): string[] {
  return i18n.t(`months.${form}`, { returnObjects: true }) as unknown as string[]
}

/** "15 дек." / "15 жел." / "Dec 15". */
export function formatDay(iso: string, { year = false }: { year?: boolean } = {}): string {
  const date = parseDay(iso)
  const month = months("short")[date.getMonth()]
  const day = i18n.resolvedLanguage === "en" ? `${month} ${date.getDate()}` : `${date.getDate()} ${month}`
  return year ? `${day} ${date.getFullYear()}` : day
}

/** "15 декабря" — a day in a sentence or a heading. */
export function formatDayLong(iso: string): string {
  const date = parseDay(iso)
  const month = months("genitive")[date.getMonth()]
  return i18n.resolvedLanguage === "en" ? `${month} ${date.getDate()}` : `${date.getDate()} ${month}`
}

/** "2026-12" → "дек." for a chart's axis, "декабрь 2026" with `long`. */
export function formatMonth(period: string, { long = false }: { long?: boolean } = {}): string {
  const [y, m] = period.split("-").map(Number)
  const name = months(long ? "long" : "short")[(m || 1) - 1]
  return long ? `${name} ${y}` : name
}
