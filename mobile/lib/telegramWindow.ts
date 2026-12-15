import { Linking } from "react-native"

// Opening the bot for "Sign in with Telegram": the link hands over to
// Telegram. (The web build, gone since ADR 0002, had to open a tab here.)
export function reserveTelegramWindow() {
  return {
    open: (url: string) => { Linking.openURL(url) },
    close: () => {},
  }
}
