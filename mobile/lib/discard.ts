import { useState } from "react"
import { useTranslation } from "react-i18next"

import { confirm } from "./confirm"

/** Whether what a form holds differs from what it opened with. */
export function useDirty(values: unknown): boolean {
  const [opened] = useState(() => JSON.stringify(values))
  return JSON.stringify(values) !== opened
}

/** Before a form with something typed in it goes away: asks first. */
export function useDiscardConfirm(dirty: boolean) {
  const { t } = useTranslation()
  return async () =>
    !dirty || confirm(t("discard.title"), t("discard.message"), t("discard.yes"), t("discard.no"))
}
