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
              <Stack.Screen name="(tabs)" />
              <Stack.Screen
                name="categories"
                options={{
                  headerShown: true,
                  title: t("nav.categories"),
                  headerStyle: { backgroundColor: colors.bg },
                  headerShadowVisible: false,
                  headerTintColor: colors.text,
                  headerTitleStyle: { fontSize: 20, fontWeight: "700" },
                }}
              />
              <Stack.Screen
                name="transaction/new"
                options={{
                  headerShown: true,
                  presentation: "modal",
                  title: t("transactions.new"),
                  headerStyle: { backgroundColor: colors.bg },
                  headerShadowVisible: false,
                  headerTintColor: colors.text,
                  headerTitleStyle: { fontSize: 20, fontWeight: "700" },
                }}
              />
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
