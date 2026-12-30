import { useCallback, useState } from "react"
import { useTranslation } from "react-i18next"
import { AccessibilityInfo } from "react-native"

import { failureText } from "../lib/failure"
import { outcome } from "../lib/haptics"

/** Why a form was not sent, kept on the form itself until the next try: a
 *  toast is drawn under a sheet or a modal, where nobody sees it. What was
 *  typed stays. */
export function useFormProblem() {
  const { t } = useTranslation()
  const [problem, setProblem] = useState<string | null>(null)

  const say = useCallback((message: string) => {
    setProblem(message)
    outcome(false)
    AccessibilityInfo.announceForAccessibility(message)
  }, [])
  /** A request failed; `fallback` when the API said nothing of its own. */
  const failedWith = useCallback((error: unknown, fallback: string) => {
    say(failureText(error, t("errors.offline"), fallback))
  }, [say, t])
  // One argument only: a mutation's onError is handed more.
  const failed = useCallback((error: unknown) => failedWith(error, t("errors.generic")), [failedWith, t])
  const clear = useCallback(() => setProblem(null), [])

  return { problem, say, failed, failedWith, clear }
}
