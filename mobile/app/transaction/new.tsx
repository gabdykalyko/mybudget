import { router, Stack, useLocalSearchParams } from "expo-router"
import { useState } from "react"
import { useTranslation } from "react-i18next"
import { AccessibilityInfo } from "react-native"

import { Button, IconButton } from "../../components/Button"
import { Card } from "../../components/Card"
import { Screen } from "../../components/Screen"
import { Text } from "../../components/Text"
import { useToast } from "../../components/Toast"
import { TransactionFields, bodyOf, emptyDraft, isComplete, missingFields } from "../../components/TransactionFields"
import { $api, invalidateMoney, type Kind } from "../../lib/client"
import { defaultAccountId } from "../../lib/defaultAccount"
import { useFormProblem } from "../../components/FormProblem"

// A new operation, opened from the home screen's "+ income" / "+ expense",
// the operations list's "+", and (on a phone) the home-screen shortcut.
export default function NewTransaction() {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, failed, clear } = useFormProblem()
  const params = useLocalSearchParams<{ type?: string }>()
  const [typed, setDraft] = useState(() => emptyDraft(params.type === "income" ? "income" : "expense" as Kind))
  const [tried, setTried] = useState(false)
  const accounts = $api.useQuery("get", "/accounts")
  const recent = $api.useQuery("get", "/transactions", { params: { query: { per_page: 100 } } })
  const choosing = typed.accountId === undefined && (accounts.isLoading || recent.isLoading)
  // Until an account is picked by hand, the one the site would pick.
  const draft = typed.accountId === undefined && !choosing
    ? { ...typed, accountId: defaultAccountId(recent.data, accounts.data) }
    : typed
  const create = $api.useMutation("post", "/transactions")

  // Back where it was opened from; a link straight to this page has nowhere
  // to go back to, so it lands on the list.
  const close = () => (router.canGoBack() ? router.back() : router.replace("/transactions"))

  function save() {
    if (!isComplete(draft)) {
      // Each field says what it lacks; VoiceOver is told at once.
      setTried(true)
      const missing = missingFields(draft)
      AccessibilityInfo.announceForAccessibility(
        [missing.amount && t("errors.amount"), missing.category && t("transactions.selectCategory")].filter(Boolean).join(". "),
      )
      return
    }
    clear()
    create.mutate(
      { body: { transaction: bodyOf(draft, { withType: true }) } },
      {
        onSuccess: () => {
          invalidateMoney()
          toast(t("transactions.saved"))
          close()
        },
        onError: (error) => failed(error),
      },
    )
  }

  return (
    <Screen>
      {/* "Save" is in the header: the number keyboard opens with the form and
          covers whatever is at the bottom of it. */}
      <Stack.Screen
        options={{
          headerLeft: () => <IconButton icon="x" label={t("common.close")} onPress={close} />,
          headerRight: () => (
            <Button small variant="ghost" title={t("common.save")} onPress={save} loading={create.isPending || choosing} />
          ),
        }}
      />
      {problem ? <Text tone="expense" accessibilityRole="alert">{problem}</Text> : null}
      <Card>
        <TransactionFields draft={draft} onChange={setDraft} showMissing={tried} />
      </Card>
    </Screen>
  )
}
