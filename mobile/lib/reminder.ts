import * as Notifications from "expo-notifications"
import { useRouter, type Href } from "expo-router"
import { useEffect } from "react"
import * as SecureStore from "expo-secure-store"
import { Platform } from "react-native"

import { formatReminder, NEW_EXPENSE, parseReminder, REMINDER_KEY, type ReminderTime } from "./reminderTime"

// The daily reminder on a phone: a local notification the system repeats at
// the chosen time, with no server and no push token. A tap opens a new
// expense (useReminderTaps in app/(tabs)/_layout.tsx). The web build has no
// reminder (reminder.web.ts).

export const remindersSupported = true

const CHANNEL = "reminders"

export function savedReminder(): ReminderTime | null {
  try {
    return parseReminder(SecureStore.getItem(REMINDER_KEY))
  } catch {
    return null
  }
}

/**
 * Turns the reminder on at `time`, or off with null. The text is in the app's
 * language at the moment; Settings sets it again when the language changes.
 * "denied" when the person has not allowed notifications.
 */
export async function setReminder(
  time: ReminderTime | null,
  text: { title: string; body: string; channel: string },
): Promise<"ok" | "denied"> {
  await Notifications.cancelAllScheduledNotificationsAsync()
  if (!time) {
    await SecureStore.deleteItemAsync(REMINDER_KEY)
    return "ok"
  }
  let permission = await Notifications.getPermissionsAsync()
  if (!permission.granted && permission.canAskAgain) permission = await Notifications.requestPermissionsAsync()
  if (!permission.granted) {
    await SecureStore.deleteItemAsync(REMINDER_KEY)
    return "denied"
  }
  if (Platform.OS === "android") {
    await Notifications.setNotificationChannelAsync(CHANNEL, {
      name: text.channel,
      importance: Notifications.AndroidImportance.DEFAULT,
    })
  }
  await Notifications.scheduleNotificationAsync({
    content: { title: text.title, body: text.body, data: { url: NEW_EXPENSE } },
    trigger: { type: Notifications.SchedulableTriggerInputTypes.DAILY, hour: time.hour, minute: time.minute, channelId: CHANNEL },
  })
  await SecureStore.setItemAsync(REMINDER_KEY, formatReminder(time))
  return "ok"
}

/**
 * A tap on the reminder, also one that started the app, opens what it points
 * at (a new expense). Used under the tabs, where the person is signed in.
 */
export function useReminderTaps(signedIn: boolean) {
  const response = Notifications.useLastNotificationResponse()
  const router = useRouter()
  useEffect(() => {
    if (!signedIn) return
    const url = response?.notification.request.content.data?.url
    if (typeof url !== "string" || !url.startsWith("/")) return
    Notifications.clearLastNotificationResponse()
    router.push(url as Href)
  }, [response, router, signedIn])
}
