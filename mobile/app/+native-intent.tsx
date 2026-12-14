import { appPath } from "../lib/links"

// Expo Router asks this before it opens a link the system handed to the app.
export function redirectSystemPath({ path }: { path: string; initial: boolean }) {
  return appPath(path)
}
