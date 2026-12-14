// Where the Rails API lives (STANDARDS §8: EXPO_PUBLIC_API_URL in every
// project). The phone builds set it in eas.json; the web build in the Docker
// image sets "/api/v1", the same origin it is served from (/app). Without it,
// the API in development on this machine.
export const API_BASE = process.env.EXPO_PUBLIC_API_URL || "http://localhost:3000/api/v1"

/** The site the API belongs to — where the public pages live (/privacy): the
 *  API's address without its "/api/v1", or this page's own origin in the web
 *  build, which calls the API at a relative "/api/v1". */
export function siteUrl(): string {
  if (API_BASE.startsWith("/")) return globalThis.location?.origin ?? ""
  return API_BASE.replace(/\/api\/v1\/?$/, "")
}
