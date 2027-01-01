import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button } from "../components/Button"
import { Card } from "../components/Card"
import { DataIcon } from "../components/DataIcon"
import { DateField } from "../components/DateField"
import { Field, cleanAmount } from "../components/Field"
import { PushedHeader } from "../components/PushedHeader"
import { Screen } from "../components/Screen"
import { Segmented } from "../components/Segmented"
import { Select } from "../components/Select"
import { Sheet } from "../components/Sheet"
import { Empty, Failed, Loading } from "../components/States"
import { Text } from "../components/Text"
import { useToast } from "../components/Toast"
import { $api, invalidateList, type Kind, type RecurringTransaction } from "../lib/client"
import { confirm } from "../lib/confirm"
import { formatDay, formatMoney, today } from "../lib/format"
import { useLargeText } from "../lib/layout"
import { accountOptions, categoryOptions } from "../lib/pickers"
import { space, usePalette } from "../lib/theme"
import { useDirty, useDiscardConfirm } from "../lib/discard"
import { useFormProblem } from "../components/FormProblem"

type Frequency = RecurringTransaction["frequency"]
const FREQUENCIES: Frequency[] = ["daily", "weekly", "monthly", "yearly"]

// The site's recurring operations page (/recurring): rent, a phone plan, a
// salary, written down by themselves on their day (the server's daily job).
// Adding, changing, pausing, resuming and deleting one.
export default function Recurring() {
  const { t } = useTranslation()
  const colors = usePalette()
  const large = useLargeText()
  const toast = useToast()
  const { data, isLoading, error, isError, refetch, isRefetching } = $api.useQuery("get", "/recurring_transactions")
  const toggle = $api.useMutation("post", "/recurring_transactions/{id}/toggle")
  const [editing, setEditing] = useState<RecurringTransaction | "new" | null>(null)
  const items = data ?? []

  const flip = (item: RecurringTransaction, failed: (error: unknown) => void) =>
    toggle.mutate(
      { params: { path: { id: item.id } } },
      {
        onSuccess: (updated) => {
          invalidateList("/recurring_transactions")
          toast(updated.is_active ? t("recurring.resumedNotice") : t("recurring.pausedNotice"))
          setEditing(null)
        },
        onError: failed,
      },
    )

  return (
    <Screen refreshing={isRefetching} onRefresh={refetch}>
      <PushedHeader addLabel={t("recurring.new")} onAdd={() => setEditing("new")} />
      {isLoading ? <Loading /> : isError && !data ? <Failed onRetry={refetch} error={error} /> : items.length === 0 ? (
        <Card>
          <Empty
            icon="repeat"
            title={t("recurring.noRecurring")}
            hint={t("recurring.addFirst")}
            action={<Button small icon="plus" title={t("common.add")} onPress={() => setEditing("new")} />}
          />
        </Card>
      ) : (
        <Card padded={false}>
          {items.map((item, index) => {
            const paused = item.is_active === false
            const title = item.description || item.category.name
            return (
              <Pressable
                key={item.id}
                accessibilityRole="button"
                accessibilityLabel={`${title}, ${formatMoney(item.amount)}${paused ? `, ${t("recurring.paused")}` : ""}`}
                onPress={() => setEditing(item)}
                style={({ pressed }) => [
                  styles.row,
                  index > 0 && { borderTopWidth: 1, borderTopColor: colors.line },
                  paused && styles.paused,
                  pressed && { backgroundColor: colors.surface2 },
                ]}
              >
                <DataIcon name={item.category.icon} color={item.category.color} size={40} />
                <View style={[styles.body, large && styles.bodyStacked]}>
                  <View style={large ? undefined : styles.grow}>
                    <Text weight="500" numberOfLines={large ? undefined : 1}>{title}</Text>
                    <Text variant="small" tone="muted" numberOfLines={large ? undefined : 1}>
                      {t(`recurring.frequencies.${item.frequency}`)}
                      {paused ? ` · ${t("recurring.paused")}` : ""}
                    </Text>
                  </View>
                  <View style={large ? undefined : styles.end}>
                    <Text weight="600" tone={item.transaction_type === "income" ? "income" : "text"}>
                      {formatMoney(item.transaction_type === "income" ? item.amount : -item.amount, { sign: true })}
                    </Text>
                    {paused ? null : (
                      <Text variant="caption" tone="muted" accessibilityLabel={`${t("recurring.nextDate")}: ${formatDay(item.next_date)}`}>
                        {formatDay(item.next_date)}
                      </Text>
                    )}
                  </View>
                </View>
              </Pressable>
            )
          })}
        </Card>
      )}
      {editing ? (
        <RecurringSheet
          key={editing === "new" ? "new" : editing.id}
          item={editing === "new" ? null : editing}
          onClose={() => setEditing(null)}
          onToggle={flip}
          toggling={toggle.isPending}
        />
      ) : null}
    </Screen>
  )
}

function RecurringSheet({
  item, onClose, onToggle, toggling,
}: { item: RecurringTransaction | null; onClose: () => void; onToggle: (item: RecurringTransaction, failed: (error: unknown) => void) => void; toggling: boolean }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, failed, clear } = useFormProblem()
  const [type, setType] = useState<Kind>(item?.transaction_type ?? "expense")
  const [amount, setAmount] = useState(item ? String(item.amount) : "")
  const [categoryId, setCategoryId] = useState<number | null>(item?.category.id ?? null)
  const [accountId, setAccountId] = useState<number>(item?.account?.id ?? 0)
  const [description, setDescription] = useState(item?.description ?? "")
  const [frequency, setFrequency] = useState<Frequency>(item?.frequency ?? "monthly")
  const [nextDate, setNextDate] = useState(item?.next_date ?? today())
  const dirty = useDirty([type, amount, categoryId, accountId, description, frequency, nextDate])
  const mayDiscard = useDiscardConfirm(dirty)
  const categories = $api.useQuery("get", "/categories", { params: { query: { type } } })
  const accounts = $api.useQuery("get", "/accounts")
  const create = $api.useMutation("post", "/recurring_transactions")
  const update = $api.useMutation("patch", "/recurring_transactions/{id}")
  const remove = $api.useMutation("delete", "/recurring_transactions/{id}")
  const ready = Number(amount) > 0 && categoryId !== null

  const done = (message: string) => {
    invalidateList("/recurring_transactions")
    toast(message)
    onClose()
  }

  function save() {
    clear()
    if (!ready) return
    const body = {
      recurring_transaction: {
        transaction_type: type, amount: Number(amount), category_id: categoryId!, account_id: accountId || null,
        description: description.trim() || null, frequency, next_date: nextDate, currency: "KZT" as const,
      },
    }
    if (item) {
      update.mutate({ params: { path: { id: item.id } }, body }, { onSuccess: () => done(t("recurring.saved")), onError: failed })
    } else {
      create.mutate({ body }, { onSuccess: () => done(t("recurring.created")), onError: failed })
    }
  }

  async function destroy() {
    clear()
    if (!item) return
    if (!(await confirm(t("common.delete"), t("recurring.deleteConfirm"), t("common.delete"), t("common.cancel")))) return
    remove.mutate({ params: { path: { id: item.id } } }, { onSuccess: () => done(t("recurring.deleted")), onError: failed })
  }

  const paused = item?.is_active === false

  return (
    <Sheet
      visible
      onClose={onClose}
      title={item ? t("recurring.edit") : t("recurring.new")}
      problem={problem}
      dirty={dirty}
      footer={
        <>
          <Button title={t("common.save")} onPress={save} loading={create.isPending || update.isPending} disabled={!ready} />
          {item ? (
            <Button
              variant="outline"
              icon={paused ? "play" : "pause"}
              title={paused ? t("recurring.resume") : t("recurring.pause")}
              onPress={async () => {
                // Pausing closes the form.
                if (!(await mayDiscard())) return
                clear()
                onToggle(item, failed)
              }}
              loading={toggling}
            />
          ) : null}
          {item ? <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} /> : null}
        </>
      }
    >
      <Segmented
        stretch
        value={type}
        options={[
          { value: "expense", label: t("transactions.expense") },
          { value: "income", label: t("transactions.income") },
        ]}
        // Categories are per type: the one picked does not carry over.
        onChange={(next) => { setType(next); setCategoryId(null) }}
      />
      <Field
        big
        label={`${t("transactions.amount")}, ₸`}
        value={amount}
        onChangeText={(text) => setAmount(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
        autoFocus={!item}
      />
      <Select
        label={t("transactions.category")}
        value={categoryId}
        options={categoryOptions(categories.data)}
        onChange={setCategoryId}
        placeholder={t("transactions.selectCategory")}
      />
      <Select
        label={t("transactions.account")}
        value={accountId}
        options={[{ value: 0, label: t("transactions.noAccount") }, ...accountOptions(accounts.data)]}
        onChange={setAccountId}
      />
      <Field label={t("transactions.description")} value={description} onChangeText={setDescription} maxLength={255} />
      <Select
        label={t("recurring.frequency")}
        value={frequency}
        options={FREQUENCIES.map((f) => ({ value: f, label: t(`recurring.frequencies.${f}`) }))}
        onChange={setFrequency}
      />
      <DateField label={t("recurring.nextDate")} value={nextDate} onChange={setNextDate} />
    </Sheet>
  )
}

const styles = StyleSheet.create({
  row: { flexDirection: "row", alignItems: "center", gap: space[3], paddingVertical: space[3], paddingHorizontal: space[4], minHeight: 64 },
  paused: { opacity: 0.6 },
  body: { flex: 1, minWidth: 0, flexDirection: "row", alignItems: "center", gap: space[3] },
  bodyStacked: { flexDirection: "column", alignItems: "stretch", gap: space[1] },
  grow: { flex: 1, minWidth: 0 },
  end: { alignItems: "flex-end" },
})
