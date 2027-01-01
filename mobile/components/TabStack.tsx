import { Stack } from "expo-router"
import { useTranslation } from "react-i18next"

import { headerOptions } from "../lib/headers"
import { usePalette } from "../lib/theme"

/** One tab's screen with its header: the system's tabs draw none. */
export function TabStack({ title }: { title: "nav.dashboard" | "nav.transactions" | "nav.accounts" | "nav.analytics" | "nav.settings" }) {
  const { t } = useTranslation()
  const colors = usePalette()
  return (
    <Stack screenOptions={headerOptions(colors)}>
      <Stack.Screen name="index" options={{ title: t(title) }} />
    </Stack>
  )
}
