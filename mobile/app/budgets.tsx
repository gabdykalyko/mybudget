import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button } from "../components/Button"
import { Card } from "../components/Card"
import { DataIcon } from "../components/DataIcon"
import { DateField } from "../components/DateField"
import { Field, cleanAmount } from "../components/Field"
import { Progress } from "../components/Progress"
import { PushedHeader } from "../components/PushedHeader"
import { Screen } from "../components/Screen"
import { Segmented } from "../components/Segmented"
import { Select } from "../components/Select"
import { Sheet } from "../components/Sheet"
import { Empty, Failed, Loading } from "../components/States"
import { Text } from "../components/Text"
import { useToast } from "../components/Toast"
import { $api, invalidateList, type Budget } from "../lib/client"
import { confirm } from "../lib/confirm"
import { formatMoney, today } from "../lib/format"
import { useLargeText } from "../lib/layout"
import { categoryOptions } from "../lib/pickers"
import { freeCategories, monthStart, usedPercent } from "../lib/plans"
import { space, usePalette } from "../lib/theme"
import { useDirty } from "../lib/discard"
import { useFormProblem } from "../components/FormProblem"

type Period = Budget["period"]
const PERIODS: Period[] = ["monthly", "weekly", "yearly"]

// The site's budgets page (/budgets): a limit per expense category for a
// month, a week or a year, with what is spent in the current one. One
// budget per category; adding, changing, deleting one.
export default function Budgets() {
  const { t } = useTranslation()
  const colors = usePalette()
  const large = useLargeText()
  const toast = useToast()
  const { data, isLoading, error, isError, refetch, isRefetching } = $api.useQuery("get", "/budgets")
  const categories = $api.useQuery("get", "/categories", { params: { query: { type: "expense" } } })
  const [editing, setEditing] = useState<Budget | "new" | null>(null)
  const budgets = data ?? []

  // Categories a new budget can go on: expense ones without a budget yet.
  const options = categoryOptions(categories.data)
  const free = freeCategories(options, budgets)
  const add = () => (free.length ? setEditing("new") : toast(t("budgets.allTaken"), "error"))

  return (
    <Screen refreshing={isRefetching} onRefresh={refetch}>
      <PushedHeader addLabel={t("budgets.new")} onAdd={add} canAdd={!categories.isLoading} />
      {isLoading ? <Loading /> : isError && !data ? <Failed onRetry={refetch} error={error} /> : budgets.length === 0 ? (
        <Card>
          <Empty
            icon="pie-chart"
            title={t("budgets.noBudgets")}
            hint={t("budgets.addFirst")}
            action={<Button small icon="plus" title={t("common.add")} onPress={add} />}
          />
        </Card>
      ) : (
        <Card padded={false}>
          {budgets.map((budget, index) => {
            const used = usedPercent(budget)
            const over = Number(budget.spent_amount) - Number(budget.amount)
            return (
              <Pressable
                key={budget.id}
                accessibilityRole="button"
                accessibilityLabel={`${budget.category.name}, ${t(`budgets.periods.${budget.period}`)}`}
                onPress={() => setEditing(budget)}
                style={({ pressed }) => [
                  styles.row,
                  index > 0 && { borderTopWidth: 1, borderTopColor: colors.line },
                  pressed && { backgroundColor: colors.surface2 },
                ]}
              >
                <View style={[styles.head, large && styles.headStacked]}>
                  <DataIcon name={budget.category.icon} color={budget.category.color} size={36} />
                  <View style={styles.grow}>
                    <Text weight="500" numberOfLines={large ? undefined : 1}>{budget.category.name}</Text>
                    <Text variant="small" tone="muted">{t(`budgets.periods.${budget.period}`)}</Text>
                  </View>
                  <View style={large ? styles.amountsStacked : styles.amounts}>
                    <Text weight="600" tone={budget.exceeded ? "expense" : "text"}>{formatMoney(Number(budget.spent_amount))}</Text>
                    <Text variant="small" tone="muted">/ {formatMoney(Number(budget.amount))}</Text>
                  </View>
                </View>
                <Progress
                  percent={Math.min(100, used)}
                  label={budget.category.name}
                  color={budget.exceeded ? colors.expense : used >= 80 ? colors.warning : colors.income}
                />
                <View style={styles.foot}>
                  <Text variant="caption" tone="muted">{used}% {t("analytics.used")}</Text>
                  {budget.exceeded ? (
                    <Text variant="caption" tone="expense">{t("analytics.exceededBy")} {formatMoney(over)}</Text>
                  ) : (
                    <Text variant="caption" tone="muted">{t("analytics.remaining")}: {formatMoney(Number(budget.remaining_amount))}</Text>
                  )}
                </View>
              </Pressable>
            )
          })}
        </Card>
      )}
      {editing ? (
        <BudgetSheet
          key={editing === "new" ? "new" : editing.id}
          budget={editing === "new" ? null : editing}
          // Editing: the budget's own category stays on the list.
          choices={editing === "new" ? free : freeCategories(options, budgets, editing.category.id)}
          onClose={() => setEditing(null)}
        />
      ) : null}
    </Screen>
  )
}

function BudgetSheet({
  budget, choices, onClose,
}: { budget: Budget | null; choices: ReturnType<typeof categoryOptions>; onClose: () => void }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, failed, clear } = useFormProblem()
  const [categoryId, setCategoryId] = useState<number | null>(budget?.category.id ?? choices[0]?.value ?? null)
  const [amount, setAmount] = useState(budget ? String(budget.amount) : "")
  const [period, setPeriod] = useState<Period>(budget?.period ?? "monthly")
  const [startDate, setStartDate] = useState(budget?.start_date ?? monthStart(today()))
  const dirty = useDirty([categoryId, amount, period, startDate])
  const create = $api.useMutation("post", "/budgets")
  const update = $api.useMutation("patch", "/budgets/{id}")
  const remove = $api.useMutation("delete", "/budgets/{id}")
  const ready = categoryId !== null && Number(amount) > 0

  const done = (message: string) => {
    invalidateList("/budgets")
    toast(message)
    onClose()
  }

  function save() {
    clear()
    if (!ready) return
    const body = { budget: { category_id: categoryId!, amount: Number(amount), period, start_date: startDate, currency: "KZT" as const } }
    if (budget) {
      update.mutate({ params: { path: { id: budget.id } }, body }, { onSuccess: () => done(t("budgets.saved")), onError: failed })
    } else {
      create.mutate({ body }, { onSuccess: () => done(t("budgets.created")), onError: failed })
    }
  }

  async function destroy() {
    clear()
    if (!budget) return
    if (!(await confirm(t("common.delete"), t("budgets.deleteConfirm"), t("common.delete"), t("common.cancel")))) return
    remove.mutate({ params: { path: { id: budget.id } } }, { onSuccess: () => done(t("budgets.deleted")), onError: failed })
  }

  return (
    <Sheet
      visible
      onClose={onClose}
      title={budget ? t("budgets.edit") : t("budgets.new")}
      problem={problem}
      dirty={dirty}
      footer={
        <>
          <Button title={t("common.save")} onPress={save} loading={create.isPending || update.isPending} disabled={!ready} />
          {budget ? <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} /> : null}
        </>
      }
    >
      <Select label={t("budgets.category")} value={categoryId} options={choices} onChange={setCategoryId} placeholder={t("transactions.selectCategory")} />
      <Field
        big
        label={`${t("budgets.amount")}, ₸`}
        value={amount}
        onChangeText={(text) => setAmount(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
        autoFocus={!budget}
      />
      <View style={styles.field}>
        <Text variant="small" tone="muted" weight="500">{t("budgets.period")}</Text>
        <Segmented stretch value={period} onChange={setPeriod} options={PERIODS.map((p) => ({ value: p, label: t(`budgets.periods.${p}`) }))} />
      </View>
      <DateField label={t("budgets.startDate")} value={startDate} onChange={setStartDate} />
    </Sheet>
  )
}

const styles = StyleSheet.create({
  row: { padding: space[4], gap: space[2] },
  head: { flexDirection: "row", alignItems: "center", gap: space[3] },
  grow: { flex: 1, minWidth: 0 },
  amounts: { alignItems: "flex-end" },
  headStacked: { flexWrap: "wrap" },
  amountsStacked: { flexBasis: "100%" },
  foot: { flexDirection: "row", flexWrap: "wrap", justifyContent: "space-between", gap: space[2] },
  field: { gap: space[1] },
})
