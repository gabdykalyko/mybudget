import type { paths } from "./api/schema"

type StartBody = NonNullable<paths["/auth/telegram"]["post"]["requestBody"]>["content"]["application/json"]

/** What starts a sign-in. The language goes with it: an account made by this
 *  sign-in starts in it (its categories and accounts are named in it). */
export function signInBody(token: string, secret: string, language: string | undefined): StartBody {
  const locale = language === "ru" || language === "kk" || language === "en" ? language : undefined
  return { token, secret, ...(locale ? { locale } : {}) }
}
