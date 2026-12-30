import { QueryClientProvider } from "@tanstack/react-query"
import { Stack, useRouter, useSegments } from "expo-router"
import { DarkTheme, DefaultTheme, ThemeProvider } from "expo-router/react-navigation"
import { StatusBar } from "expo-status-bar"
import { useEffect } from "react"
import { useTranslation } from "react-i18next"

import { ToastProvider } from "../components/Toast"
import { Unreachable } from "../components/Unreachable"
import { AuthProvider, useAuth } from "../lib/auth"
import { queryClient } from "../lib/client"
import "../lib/i18n"
import { withSentry } from "../lib/sentry"
import { useIsDark, usePalette } from "../lib/theme"

// A screen opened by a link still has the tabs under it, so the system's back
// button is there on every one.
export const unstable_settings = { initialRouteName: "(tabs)" }

// Signed out → the sign-in screen; signed in → the tabs. Offline on launch
// keeps the session and shows <Unreachable /> instead.
function AuthGate() {
  const { user, loading, unreachable } = useAuth()
  const segments = useSegments()
  const router = useRouter()

  useEffect(() => {
    if (loading || unreachable) return
    const inAuthGroup = segments[0] === "(auth)"
    if (!user && !inAuthGroup) router.replace("/login")
    else if (user && inAuthGroup) router.replace("/")
  }, [user, loading, unreachable, segments, router])

  return null
}

function RootLayout() {
  const { t } = useTranslation()
  const colors = usePalette()
  const dark = useIsDark()
  const base = dark ? DarkTheme : DefaultTheme
  // The navigator's own surfaces (headers, tab bar, the space behind a
  // screen) in the same tokens as the screens.
  const theme = {
    ...base,
    dark,
    colors: {
      ...base.colors,
      primary: colors.accent,
      background: colors.bg,
      card: colors.tabbar,
      text: colors.text,
      border: colors.line,
      notification: colors.expense,
    },
  }
  // A screen pushed over the tabs (categories, budgets, goals, recurring
  // operations, a new operation): a header in the page's colours.
  const header = {
    headerShown: true,
    // The chevron alone: the previous screen's name was the group's, "(tabs)".
    headerBackButtonDisplayMode: "minimal" as const,
    headerStyle: { backgroundColor: colors.bg },
    headerShadowVisible: false,
    headerTintColor: colors.text,
    headerTitleStyle: { fontSize: 20, fontWeight: "700" as const },
  }

  return (
    <ThemeProvider value={theme}>
      <QueryClientProvider client={queryClient}>
        <AuthProvider>
          <ToastProvider>
            <AuthGate />
            <Unreachable />
            <StatusBar style="auto" />
            <Stack screenOptions={{ headerShown: false }}>
              <Stack.Screen name="(auth)" />
              {/* The title is what VoiceOver reads on the back button. */}
              <Stack.Screen name="(tabs)" options={{ title: t("common.back") }} />
              <Stack.Screen name="categories" options={{ ...header, title: t("nav.categories") }} />
              <Stack.Screen name="budgets" options={{ ...header, title: t("budgets.title") }} />
              <Stack.Screen name="goals" options={{ ...header, title: t("goals.title") }} />
              <Stack.Screen name="recurring" options={{ ...header, title: t("recurring.title") }} />
              <Stack.Screen name="transaction/new" options={{ ...header, presentation: "modal", title: t("transactions.new") }} />
            </Stack>
          </ToastProvider>
        </AuthProvider>
      </QueryClientProvider>
    </ThemeProvider>
  )
}

// Reports crashes to Sentry when EXPO_PUBLIC_SENTRY_DSN is set; otherwise the
// layout as it is.
export default withSentry(RootLayout)
