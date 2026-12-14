// A link to the site that the system hands to the app (universal links on
// iOS, app links on Android; AppLinksController on the API says which paths
// the app claims: /app/...). The site keeps the app's screens under /app, the
// app has them at its root: https://budget.hokage.dev/app/transactions opens
// /transactions. Anything else (the app's own budget:// scheme, Expo Go's)
// passes through untouched.
const SITE = /^https?:\/\/[^/]+(?=\/|$)/
const APP = /^\/app(?=\/|\?|$)/

export function appPath(path: string): string {
  if (!path.startsWith("/") && !SITE.test(path)) return path
  const rest = path.replace(SITE, "").replace(APP, "")
  if (rest === "" || rest.startsWith("?")) return `/${rest}`
  return rest
}
