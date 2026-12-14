import Feather from "@expo/vector-icons/Feather"
import { Tabs } from "expo-router"
import type { ComponentProps } from "react"
import { Platform, View, type ColorValue } from "react-native"
import { useTranslation } from "react-i18next"

import { Loading } from "../../components/States"
import { useAuth } from "../../lib/auth"
import { useWide } from "../../lib/layout"
import { useQuickActions } from "../../lib/quickActions"
import { useReminderTaps } from "../../lib/reminder"
import { usePalette } from "../../lib/theme"

type Icon = ComponentProps<typeof Feather>["name"]
const icon = (name: Icon) => function TabIcon({ color }: { color: ColorValue }) {
  return <Feather name={name} size={22} color={color as string} />
}

// The sections web/ had, in its order: a bar at the bottom of a phone, a rail
// on the left of a wide screen (web/ had a sidebar there).
export default function TabsLayout() {
  const { t } = useTranslation()
  const colors = usePalette()
  const wide = useWide()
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
    <Tabs
      screenOptions={{
        tabBarPosition: wide ? "left" : "bottom",
        tabBarVariant: wide ? "material" : "uikit",
        tabBarLabelPosition: wide ? "beside-icon" : "below-icon",
        tabBarActiveTintColor: colors.accent,
        tabBarInactiveTintColor: colors.muted,
        tabBarStyle: wide
          ? { backgroundColor: colors.tabbar, borderRightColor: colors.line, minWidth: 220 }
          : {
              backgroundColor: colors.tabbar,
              borderTopColor: colors.line,
              // A browser has no safe area to pad the labels away from the edge.
              ...(Platform.OS === "web" ? { height: 60, paddingBottom: 6 } : null),
            },
        // Five sections on a 390 px phone: "Операциялар" needs the whole width.
        tabBarLabelStyle: { fontSize: wide ? 15 : 10, fontWeight: "500", letterSpacing: wide ? 0 : -0.3 },
        tabBarItemStyle: wide ? undefined : { paddingHorizontal: 0 },
        headerStyle: { backgroundColor: colors.bg },
        headerShadowVisible: false,
        headerTitleStyle: { fontSize: 20, fontWeight: "700", color: colors.text },
        headerTitleAlign: "left",
      }}
    >
      <Tabs.Screen name="index" options={{ title: t("nav.dashboard"), tabBarIcon: icon("home") }} />
      <Tabs.Screen name="transactions" options={{ title: t("nav.transactions"), tabBarIcon: icon("list") }} />
      <Tabs.Screen name="accounts" options={{ title: t("nav.accounts"), tabBarIcon: icon("credit-card") }} />
      <Tabs.Screen name="analytics" options={{ title: t("nav.analytics"), tabBarIcon: icon("pie-chart") }} />
      <Tabs.Screen name="settings" options={{ title: t("nav.settings"), tabBarIcon: icon("settings") }} />
    </Tabs>
  )
}
