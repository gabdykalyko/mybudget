// The daily reminder to write down the day's spending: off, or a time of day.
// Kept on the device (like the language), not in the profile: it is about
// this phone's notifications. Shared by reminder.ts and its web stand-in.

export type ReminderTime = { hour: number; minute: number }

/** The times Settings offers, mostly in the evening, when the day's spending is known. */
export const REMINDER_HOURS = [9, 13, 19, 20, 21, 22] as const

export const REMINDER_KEY = "budget.reminder"

/** What the store holds ("21:00"), or null for off and for anything it does not understand. */
export function parseReminder(raw: string | null | undefined): ReminderTime | null {
  const match = raw?.match(/^(\d{1,2}):(\d{2})$/)
  if (!match) return null
  const hour = Number(match[1])
  const minute = Number(match[2])
  if (hour > 23 || minute > 59) return null
  return { hour, minute }
}

export function formatReminder({ hour, minute }: ReminderTime): string {
  return `${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}`
}

/** Where a tap on the reminder or a home-screen shortcut goes. */
export const NEW_EXPENSE = "/transaction/new?type=expense"
export const NEW_INCOME = "/transaction/new?type=income"
