import { router, Stack, useLocalSearchParams, useNavigation } from "expo-router"
import { usePreventRemove } from "expo-router/react-navigation"
import { useEffect, useState } from "react"
import { useTranslation } from "react-i18next"
import { AccessibilityInfo } from "react-native"

import { Button, IconButton } from "../../components/Button"
import { Card } from "../../components/Card"
import { Screen } from "../../components/Screen"
import { Text } from "../../components/Text"
import { useToast } from "../../components/Toast"
import { TransactionFields, bodyOf, emptyDraft, hasInput, isComplete, missingFields } from "../../components/TransactionFields"
import { useAuth } from "../../lib/auth"
import { $api, invalidateMoney, type Kind } from "../../lib/client"
import { defaultAccountId } from "../../lib/defaultAccount"
import { useDiscardConfirm } from "../../lib/discard"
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

  // A swipe down, the cross or the system's back would drop what is typed.
  // Not after saving, and not when the session has ended.
  const { user } = useAuth()
  const navigation = useNavigation()
  const [saved, setSaved] = useState(false)
  const dirty = hasInput(typed)
  const mayDiscard = useDiscardConfirm(dirty)
  usePreventRemove(dirty && !saved && !!user, async ({ data }) => {
    if (await mayDiscard()) navigation.dispatch(data.action)
  })
  useEffect(() => {
    if (saved) close()
  }, [saved])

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
          setSaved(true)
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
