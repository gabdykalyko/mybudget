import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState } from "react"
import type { ReactNode } from "react"
import { AppState, Linking } from "react-native"

import { fetchClient, queryClient, whenUnauthorized } from "./client"
import i18n from "./i18n"
import { offline } from "./offline"
import { signInBody } from "./signIn"
import type { User } from "./client"
import { forgetSession, mayBeSignedIn, pollSignIn } from "./session"
import { reserveTelegramWindow } from "./telegramWindow"
import { randomToken } from "./random"

/** How a Telegram sign-in ended, for the sign-in screen to say. */
export type TelegramOutcome = "signedIn" | "rejected" | "expired" | "cancelled" | "unavailable" | "failed"

const POLL_MS = 2000
const TIMEOUT_MS = 10 * 60 * 1000

interface AuthState {
  user: User | null
  loading: boolean
  /** Signed in, but the API could not be reached (offline, a deploy): show
   *  "no connection" and a retry, never the sign-in screen. */
  unreachable: boolean
  /** The only way in (STANDARDS §2): opens the bot in Telegram and waits
   *  (polling) until the person presses, there, the two-digit code handed to
   *  `onCode` (number matching: the screen shows it). A new Telegram account
   *  becomes a new Budget account on its first confirmation. */
  signInWithTelegram: (onCode: (code: string) => void) => Promise<TelegramOutcome>
  /** Stops a sign-in that is waiting. */
  cancelTelegram: () => void
  /** Opens the bot again for the sign-in that is waiting. */
  reopenTelegram: () => void
  logout: () => Promise<void>
  /** Ends every session of this person, on every device and the site. */
  logoutEverywhere: () => Promise<void>
  deleteAccount: () => Promise<void>
  refresh: () => Promise<void>
  setUser: (user: User) => void
}

const AuthContext = createContext<AuthState | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null)
  const [loading, setLoading] = useState(true)
  const [unreachable, setUnreachable] = useState(false)
  const telegramUrl = useRef<string | null>(null)

  const signedOut = useCallback(async () => {
    // Nothing one person saw stays cached, in memory or on disk, for the
    // next one on this device.
    offline.wipe()
    queryClient.clear()
    await forgetSession()
    setUser(null)
    setUnreachable(false)
  }, [])

  // Any call answered 401 means the session is over (expired, revoked).
  useEffect(() => {
    whenUnauthorized(() => { signedOut() })
    return () => whenUnauthorized(null)
  }, [signedOut])

  // No network, or the server is down: keep the session, and show what was
  // read before if there is any.
  const showSaved = useCallback(async () => {
    const saved = await offline.restore()
    if (saved) setUser((current) => current ?? saved)
    setUnreachable(true)
  }, [])

  const refresh = useCallback(async () => {
    // Signed out for sure when the phone holds no token: nothing to ask.
    if (!(await mayBeSignedIn())) {
      offline.wipe()
      setUser(null)
      setUnreachable(false)
      setLoading(false)
      return
    }
    try {
      const { data, response } = await fetchClient.GET("/user")
      if (data) {
        await offline.adopt(data)
        setUser(data)
        setUnreachable(false)
      } else if (response.status === 401) {
        await signedOut()
        setUnreachable(false)
      } else {
        await showSaved()
      }
    } catch {
      await showSaved()
    } finally {
      setLoading(false)
    }
  }, [signedOut, showSaved])

  useEffect(() => {
    Promise.resolve().then(refresh)
  }, [refresh])

  // Bumped to stop a waiting sign-in (cancel, or a new one); `wake` asks
  // again at once when the person comes back from Telegram.
  const attempt = useRef(0)
  const wake = useRef<(() => void) | null>(null)

  useEffect(() => {
    const sub = AppState.addEventListener("change", (state) => {
      if (state === "active") wake.current?.()
    })
    return () => sub.remove()
  }, [])

  const cancelTelegram = useCallback(() => {
    attempt.current += 1
    wake.current?.()
  }, [])

  const signInWithTelegram = useCallback(async (onCode: (code: string) => void): Promise<TelegramOutcome> => {
    const mine = ++attempt.current
    const tab = reserveTelegramWindow()
    const pause = () => new Promise<void>((resolve) => {
      const timer = setTimeout(done, POLL_MS)
      function done() { clearTimeout(timer); wake.current = null; resolve() }
      wake.current = done
    })
    try {
      // The token goes into the t.me link; the secret never leaves this device
      // except to prove, when polling, that this device started the sign-in.
      const token = randomToken(32)
      const secret = randomToken(43)
      const { data, response } = await fetchClient.POST("/auth/telegram", { body: signInBody(token, secret, i18n.resolvedLanguage) })
      if (!data) {
        tab.close()
        return response.status === 503 ? "unavailable" : "failed"
      }
      telegramUrl.current = data.url
      onCode(data.code)
      tab.open(data.url)

      const startedAt = Date.now()
      while (Date.now() - startedAt < TIMEOUT_MS) {
        await pause()
        if (attempt.current !== mine) return "cancelled"
        // Coming back from Telegram can drop a request: ask again next time.
        const answer = await pollSignIn(token, secret).catch(() => null)
        if (attempt.current !== mine) return "cancelled"
        if (answer?.status === "confirmed" && answer.user) {
          setUnreachable(false)
          await offline.adopt(answer.user)
          setUser(answer.user)
          return "signedIn"
        }
        if (answer?.status === "rejected" || answer?.status === "expired") return answer.status
      }
      return "expired"
    } catch {
      tab.close()
      return "failed"
    }
  }, [])

  const reopenTelegram = useCallback(() => {
    if (telegramUrl.current) Linking.openURL(telegramUrl.current)
  }, [])

  const logout = useCallback(async () => {
    await fetchClient.DELETE("/auth/sign_out").catch(() => null)
    await signedOut()
  }, [signedOut])

  const logoutEverywhere = useCallback(async () => {
    const { response } = await fetchClient.DELETE("/user/sessions")
    if (!response.ok) throw new Error(`Sign out everywhere failed: ${response.status}`)
    await signedOut()
  }, [signedOut])

  const deleteAccount = useCallback(async () => {
    const { response } = await fetchClient.DELETE("/user")
    if (!response.ok) throw new Error(`Account deletion failed: ${response.status}`)
    await signedOut()
  }, [signedOut])

  const value = useMemo(
    () => ({
      user, loading, unreachable, signInWithTelegram, cancelTelegram, reopenTelegram,
      logout, logoutEverywhere, deleteAccount, refresh, setUser,
    }),
    [user, loading, unreachable, signInWithTelegram, cancelTelegram, reopenTelegram, logout, logoutEverywhere, deleteAccount, refresh],
  )
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}

export function useAuth(): AuthState {
  const ctx = useContext(AuthContext)
  if (!ctx) throw new Error("useAuth must be used inside AuthProvider")
  return ctx
}
