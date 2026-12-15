import { appPath } from "../lib/links"

// Expo Router asks this before it opens a link the system handed to the app:
// a site page or an old /app address becomes the app's own screen (lib/links.ts).
export function redirectSystemPath({ path }: { path: string; initial: boolean }) {
  return appPath(path)
}
