import * as QuickActions from "expo-quick-actions"
import { useQuickActionRouting } from "expo-quick-actions/router"
import { useEffect } from "react"
import { Platform } from "react-native"
import { useTranslation } from "react-i18next"

import { NEW_EXPENSE, NEW_INCOME } from "./reminderTime"

// Long-press on the app's icon: a new expense or a new income straight from
// the home screen, the quick entry the app exists for (hokage-ops migration
// plan, mybudget step 6). Set while the person is signed in, in the app's
// language, and taken away on sign-out. The web build has none (the package's
// web stand-in does nothing).
export function useQuickActions(signedIn: boolean) {
  const { t, i18n } = useTranslation()
  useQuickActionRouting()

  useEffect(() => {
    if (Platform.OS === "web" || !signedIn) return
    QuickActions.setItems([
      {
        id: "expense",
        title: t("quickActions.expense"),
        icon: Platform.OS === "ios" ? "symbol:minus.circle" : null,
        params: { href: NEW_EXPENSE },
      },
      {
        id: "income",
        title: t("quickActions.income"),
        icon: Platform.OS === "ios" ? "symbol:plus.circle" : null,
        params: { href: NEW_INCOME },
      },
    ]).catch(() => {})
    return () => {
      QuickActions.setItems([]).catch(() => {})
    }
  }, [t, i18n.language, signedIn])
}
