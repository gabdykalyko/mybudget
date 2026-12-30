import { NativeTabs } from "expo-router/unstable-native-tabs"
import { View } from "react-native"
import { useTranslation } from "react-i18next"

import { Loading } from "../../components/States"
import { useAuth } from "../../lib/auth"
import { useQuickActions } from "../../lib/quickActions"
import { useReminderTaps } from "../../lib/reminder"
import { usePalette } from "../../lib/theme"

// SF Symbols on iOS, Material symbols on Android.
const TABS = [
  { name: "(home)", title: "nav.dashboard", sf: { default: "house", selected: "house.fill" }, md: "home" },
  { name: "transactions", title: "nav.transactions", sf: { default: "list.bullet", selected: "list.bullet" }, md: "list" },
  { name: "accounts", title: "nav.accounts", sf: { default: "creditcard", selected: "creditcard.fill" }, md: "credit_card" },
  { name: "analytics", title: "nav.analytics", sf: { default: "chart.pie", selected: "chart.pie.fill" }, md: "pie_chart" },
  { name: "settings", title: "nav.settings", sf: { default: "gearshape", selected: "gearshape.fill" }, md: "settings" },
] as const

// The sections web/ had, in its order, in the system's own tab bar: it speaks
// for itself to VoiceOver and becomes a sidebar on an iPad.
export default function TabsLayout() {
  const { t } = useTranslation()
  const colors = usePalette()
  const { user } = useAuth()
  // Under the tabs, so only for a signed-in person: a tap on the daily
  // reminder and the home-screen shortcuts open a new operation.
  useReminderTaps(!!user)
  useQuickActions(!!user)
  // Nothing here is asked of the API before the session is known: the gate
  // in app/_layout.tsx sends a signed-out visitor to the sign-in screen.
  if (!user) {
    return <View style={{ flex: 1, backgroundColor: colors.bg }}><Loading /></View>
  }
  return (
    <NativeTabs tintColor={colors.accent} sidebarAdaptable>
      {TABS.map((tab) => (
        <NativeTabs.Trigger key={tab.name} name={tab.name}>
          <NativeTabs.Trigger.Icon sf={tab.sf} md={tab.md} />
          <NativeTabs.Trigger.Label>{t(tab.title)}</NativeTabs.Trigger.Label>
        </NativeTabs.Trigger>
      ))}
    </NativeTabs>
  )
}
