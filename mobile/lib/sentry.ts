import * as Sentry from "@sentry/react-native"

// Crash and error reports, only when EXPO_PUBLIC_SENTRY_DSN is set (STANDARDS
// §5, §8): a development run, Expo Go and a build without it send nothing.
// No default PII: a crash report needs the stack, not whose money it was —
// no amounts, descriptions or Telegram data leave the device (CLAUDE.md).
const dsn = process.env.EXPO_PUBLIC_SENTRY_DSN

if (dsn) {
  Sentry.init({
    dsn,
    sendDefaultPii: false,
    environment: __DEV__ ? "development" : "production",
    release: process.env.EXPO_PUBLIC_SENTRY_RELEASE || undefined,
    // Breadcrumbs from the console and from network calls can carry what a
    // person typed (a description) or an amount in a URL: none are sent.
    beforeBreadcrumb: (crumb) => (crumb.category === "console" || crumb.category === "fetch" || crumb.category === "xhr" ? null : crumb),
  })
}

export const withSentry = <T,>(component: T): T => (dsn ? (Sentry.wrap(component as never) as T) : component)
