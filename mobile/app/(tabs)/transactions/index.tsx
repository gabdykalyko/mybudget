import { router, useNavigation } from "expo-router"
import { useLayoutEffect, useState } from "react"
import { StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button, IconButton } from "../../../components/Button"
import { Card } from "../../../components/Card"
import { RangeFilter } from "../../../components/RangeFilter"
import { Screen } from "../../../components/Screen"
import { Segmented } from "../../../components/Segmented"
import { Select } from "../../../components/Select"
import { Sheet } from "../../../components/Sheet"
import { Empty, Failed, Loading } from "../../../components/States"
import { useToast } from "../../../components/Toast"
import { TransactionFields, bodyOf, draftOf, isComplete, type TransactionDraft } from "../../../components/TransactionFields"
import { TransactionRow } from "../../../components/TransactionRow"
import { $api, invalidateMoney, type Kind, type Transaction } from "../../../lib/client"
import { confirm } from "../../../lib/confirm"
import type { Range } from "../../../lib/dates"
import { accountOptions } from "../../../lib/pickers"
import { space } from "../../../lib/theme"
import { useDirty } from "../../../lib/discard"
import { useFormProblem } from "../../../components/FormProblem"

type TypeFilter = "all" | Kind

// Every operation, filtered as on web/: by type, by period and by account.
// A tap opens it to change or delete.
export default function Transactions() {
  const { t } = useTranslation()
  const navigation = useNavigation()
  const [type, setType] = useState<TypeFilter>("all")
  const [range, setRange] = useState<Range | null>(null)
  const [accountId, setAccountId] = useState<number>(0)
  const [editing, setEditing] = useState<Transaction | null>(null)

  const accounts = $api.useQuery("get", "/accounts")
  const list = $api.useQuery("get", "/transactions", {
    params: {
      query: {
        per_page: 100,
        ...(type === "all" ? {} : { type }),
        ...(accountId ? { account_id: accountId } : {}),
        ...(range ?? {}),
      },
    },
  })

  useLayoutEffect(() => {
    navigation.setOptions({
      headerRight: () => (
        <View style={styles.headerRight}>
          <IconButton icon="plus" tone="accent" label={t("transactions.new")} onPress={() => router.push("/transaction/new")} />
        </View>
      ),
    })
  }, [navigation, t])

  return (
    <Screen refreshing={list.isRefetching} onRefresh={list.refetch}>
      <View style={styles.filters}>
        <Segmented
          stretch
          value={type}
          onChange={setType}
          options={[
            { value: "all", label: t("common.all") },
            { value: "expense", label: t("transactions.expense") },
            { value: "income", label: t("transactions.income") },
          ]}
        />
        <View style={styles.row}>
          <RangeFilter value={range} onChange={setRange} />
        </View>
        <Select
          label={t("transactions.account")}
          value={accountId}
          onChange={setAccountId}
          options={[{ value: 0, label: t("transactions.allAccounts") }, ...accountOptions(accounts.data)]}
        />
      </View>

      <Card padded={false}>
        {list.isLoading ? <Loading /> : list.isError && !list.data ? <Failed onRetry={list.refetch} error={list.error} /> : (list.data ?? []).length === 0 ? (
          <Empty
            icon="list"
            title={t("transactions.noTransactions")}
            hint={t("transactions.addFirst")}
            action={<Button small icon="plus" title={t("common.add")} onPress={() => router.push("/transaction/new")} />}
          />
        ) : (
          <View style={styles.list}>
            {(list.data ?? []).map((item) => (
              <TransactionRow key={item.id} item={item} onPress={() => setEditing(item)} />
            ))}
          </View>
        )}
      </Card>

      {editing ? <EditSheet item={editing} onClose={() => setEditing(null)} /> : null}
    </Screen>
  )
}

function EditSheet({ item, onClose }: { item: Transaction; onClose: () => void }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, failed, clear } = useFormProblem()
  const [draft, setDraft] = useState<TransactionDraft>(() => draftOf(item))
  const [tried, setTried] = useState(false)
  const dirty = useDirty(draft)
  const update = $api.useMutation("patch", "/transactions/{id}")
  const remove = $api.useMutation("delete", "/transactions/{id}")
  const path = { id: item.id }

  function save() {
    if (!isComplete(draft)) {
      setTried(true)
      return
    }
    clear()
    update.mutate(
      { params: { path }, body: { transaction: bodyOf(draft, { withType: false }) } },
      {
        onSuccess: () => { invalidateMoney(); toast(t("transactions.saved")); onClose() },
        onError: (error) => failed(error),
      },
    )
  }

  async function destroy() {
    const yes = await confirm(t("common.delete"), t("transactions.deleteConfirm"), t("common.delete"), t("common.cancel"))
    if (!yes) return
    clear()
    remove.mutate(
      { params: { path } },
      {
        onSuccess: () => { invalidateMoney(); toast(t("transactions.deleted")); onClose() },
        onError: (error) => failed(error),
      },
    )
  }

  return (
    <Sheet
      visible
      onClose={onClose}
      title={t("transactions.editTransaction")}
      problem={problem}
      dirty={dirty}
      footer={
        <>
          <Button title={t("transactions.saveChanges")} onPress={save} loading={update.isPending} />
          <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} />
        </>
      }
    >
      <TransactionFields editing draft={draft} onChange={setDraft} showMissing={tried} />
    </Sheet>
  )
}

const styles = StyleSheet.create({
  filters: { gap: space[3] },
  row: { flexDirection: "row", flexWrap: "wrap", gap: space[2] },
  list: { paddingVertical: space[2] },
  headerRight: { marginRight: space[2] },
})
