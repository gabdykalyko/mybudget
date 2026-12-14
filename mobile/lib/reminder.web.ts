import type { ReminderTime } from "./reminderTime"

// The web build has no daily reminder: a browser tab is not there at nine in
// the evening. Settings hides the option (remindersSupported).

export const remindersSupported = false

export function savedReminder(): ReminderTime | null {
  return null
}

export async function setReminder(): Promise<"ok" | "denied"> {
  return "ok"
}

export function useReminderTaps(_signedIn: boolean) {}
