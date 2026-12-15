// A link to the site that the system hands to the app (universal links on
// iOS, app links on Android; AppLinksController on the API says which paths
// the app claims). Two kinds:
//
// - The site's pages after sign-in, in any language: /transactions,
//   /kk/goals/3/edit. Each opens the app's screen for the same thing; a form
//   for one record opens its list, where the record is a tap away.
// - The old web build's /app/... (links sent before ADR 0002): the app had
//   its screens at the same paths without /app.
//
// Anything else (the app's own budget:// scheme, Expo Go's, the app's own
// paths) passes through untouched.
const SITE = /^https?:\/\/[^/]+(?=\/|$)/
const APP = /^\/app(?=\/|\?|$)/
const LOCALE = /^\/(kk|en)(?=\/|\?|$)/

// The site's sections → the app's screens (api/config/routes.rb,
// mobile/app/). A section's subpages (new, edit) open the same screen,
// except a new operation, which the app has as a screen of its own.
const SECTIONS: Record<string, string> = {
  dashboard: "/",
  transactions: "/transactions",
  transfers: "/accounts",
  accounts: "/accounts",
  categories: "/categories",
  analytics: "/analytics",
  budgets: "/budgets",
  goals: "/goals",
  recurring: "/recurring",
  settings: "/settings",
  more: "/settings",
}

export function appPath(path: string): string {
  if (!path.startsWith("/") && !SITE.test(path)) return path
  const local = path.replace(SITE, "")
  if (APP.test(local)) {
    const rest = local.replace(APP, "")
    return rest === "" || rest.startsWith("?") ? `/${rest}` : rest
  }

  const [pathname, query] = splitQuery(local.replace(LOCALE, ""))
  const [section, ...sub] = pathname.split("/").filter(Boolean)
  const screen = section ? SECTIONS[section] : undefined
  if (!screen) return local
  if (section === "transactions" && sub[0] === "new") return `/transaction/new${query}`
  return screen
}

function splitQuery(path: string): [string, string] {
  const at = path.indexOf("?")
  return at < 0 ? [path, ""] : [path.slice(0, at), path.slice(at)]
}
