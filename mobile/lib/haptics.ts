import * as Haptics from "expo-haptics"

// A small tap the hand feels. A phone without the motor, or with it turned
// off, says nothing: that is not an error.

/** A choice was changed. */
export function tick() {
  Haptics.selectionAsync().catch(() => {})
}

/** Something was saved, or could not be. */
export function outcome(ok: boolean) {
  const type = ok ? Haptics.NotificationFeedbackType.Success : Haptics.NotificationFeedbackType.Error
  Haptics.notificationAsync(type).catch(() => {})
}
