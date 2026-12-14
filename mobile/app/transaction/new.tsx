import { router, Stack, useLocalSearchParams } from "expo-router"
import { useState } from "react"
import { useTranslation } from "react-i18next"

import { Button, IconButton } from "../../components/Button"
import { Card } from "../../components/Card"
import { Screen } from "../../components/Screen"
import { useToast } from "../../components/Toast"
import { TransactionFields, bodyOf, emptyDraft, isComplete } from "../../components/TransactionFields"
import { $api, errorMessage, invalidateMoney, type Kind } from "../../lib/client"

// A new operation, opened from the home screen's "+ income" / "+ expense",
// the operations list's "+", and (on a phone) the home-screen shortcut.
export default function NewTransaction() {
  const { t } = useTranslation()
  const toast = useToast()
  const params = useLocalSearchParams<{ type?: string }>()
  const [draft, setDraft] = useState(() => emptyDraft(params.type === "income" ? "income" : "expense" as Kind))
  const create = $api.useMutation("post", "/transactions")

  // Back where it was opened from; a link straight to this page has nowhere
  // to go back to, so it lands on the list.
  const close = () => (router.canGoBack() ? router.back() : router.replace("/transactions"))

  function save() {
    if (!isComplete(draft)) {
      toast(t("errors.required"), "error")
      return
    }
    create.mutate(
      { body: { transaction: bodyOf(draft, { withType: true }) } },
      {
        onSuccess: () => {
          invalidateMoney()
          toast(t("transactions.saved"))
          close()
        },
        onError: (error) => toast(errorMessage(error) ?? t("errors.generic"), "error"),
      },
    )
  }

  return (
    <Screen>
      <Stack.Screen options={{ headerLeft: () => <IconButton icon="x" label={t("common.close")} onPress={close} /> }} />
      <Card>
        <TransactionFields draft={draft} onChange={setDraft} />
      </Card>
      <Button title={t("common.save")} onPress={save} loading={create.isPending} disabled={!isComplete(draft)} />
    </Screen>
  )
}
