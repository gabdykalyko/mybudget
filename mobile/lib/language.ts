import { getLocales } from "expo-localization"
import * as SecureStore from "expo-secure-store"

// The app's language on a phone: what the person picked in Settings, kept on
// the device; before that, the phone's own language if Budget speaks it, and
// Russian otherwise (STANDARDS §6). The web build reads the link and the
// browser instead (language.web.ts).
export type AppLanguage = "ru" | "kk" | "en"

export const LANGUAGES: AppLanguage[] = ["ru", "kk", "en"]
const KEY = "budget.lang"

const pick = (value: string | null | undefined): AppLanguage | null =>
  LANGUAGES.find((lng) => value?.toLowerCase().startsWith(lng)) ?? null

export function initialLanguage(): AppLanguage {
  try {
    const saved = pick(SecureStore.getItem(KEY))
    if (saved) return saved
  } catch {
    // No store (a test): the phone's language decides.
  }
  for (const locale of getLocales()) {
    const found = pick(locale.languageCode)
    if (found) return found
  }
  return "ru"
}

export function rememberLanguage(lng: AppLanguage) {
  SecureStore.setItemAsync(KEY, lng).catch(() => {})
}
