import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button } from "../components/Button"
import { Card } from "../components/Card"
import { ColorPicker } from "../components/ColorPicker"
import { DataIcon, GOAL_ICONS } from "../components/DataIcon"
import { DateField } from "../components/DateField"
import { Field, cleanAmount } from "../components/Field"
import { IconPicker } from "../components/IconPicker"
import { Progress } from "../components/Progress"
import { PushedHeader } from "../components/PushedHeader"
import { Screen } from "../components/Screen"
import { Segmented } from "../components/Segmented"
import { Sheet } from "../components/Sheet"
import { Empty, Failed, Loading } from "../components/States"
import { Text } from "../components/Text"
import { useToast } from "../components/Toast"
import { $api, invalidateList, type Goal } from "../lib/client"
import { confirm } from "../lib/confirm"
import { formatDay, formatMoney, today } from "../lib/format"
import { useLargeText } from "../lib/layout"
import { goalTime } from "../lib/plans"
import { space, swatches, usePalette } from "../lib/theme"
import { useDirty } from "../lib/discard"
import { useFormProblem } from "../components/FormProblem"

// The site's goals page (/goals): what a person saves towards, how far along
// each is, by when; adding, changing, deleting a goal and topping one up.
export default function Goals() {
  const { t } = useTranslation()
  const colors = usePalette()
  const large = useLargeText()
  const { data, isLoading, error, isError, refetch, isRefetching } = $api.useQuery("get", "/goals")
  const [editing, setEditing] = useState<Goal | "new" | null>(null)
  const [topping, setTopping] = useState<Goal | null>(null)
  const goals = data ?? []

  return (
    <Screen refreshing={isRefetching} onRefresh={refetch}>
      <PushedHeader addLabel={t("goals.new")} onAdd={() => setEditing("new")} />
      {isLoading ? <Loading /> : isError && !data ? <Failed onRetry={refetch} error={error} /> : goals.length === 0 ? (
        <Card>
          <Empty
            icon="target"
            title={t("goals.noGoals")}
            hint={t("goals.addFirst")}
            action={<Button small icon="plus" title={t("common.add")} onPress={() => setEditing("new")} />}
          />
        </Card>
      ) : (
        goals.map((goal) => (
          <Card key={goal.id} padded={false}>
            <Pressable
              accessibilityRole="button"
              accessibilityLabel={`${goal.name}, ${t("common.edit")}`}
              onPress={() => setEditing(goal)}
              style={({ pressed }) => [styles.goal, pressed && { backgroundColor: colors.surface2 }]}
            >
              <View style={styles.head}>
                <DataIcon name={goal.icon ?? "target"} color={goal.color} size={40} />
                <View style={styles.grow}>
                  <Text weight="600" numberOfLines={large ? undefined : 1}>{goal.name}</Text>
                  <Deadline goal={goal} />
                </View>
                <Text weight="600">{Math.round(goal.progress_percentage)}%</Text>
              </View>
              <Progress percent={goal.progress_percentage} color={goal.completed ? colors.income : goal.color} label={goal.name} />
              <View style={styles.foot}>
                <Text variant="small">
                  <Text variant="small" weight="600">{formatMoney(goal.current_amount)}</Text>
                  <Text variant="small" tone="muted"> {t("goals.ofTarget", { target: formatMoney(goal.target_amount) })}</Text>
                </Text>
                {goal.completed ? null : (
                  <Text variant="small" tone="muted">{t("analytics.remaining")}: {formatMoney(goal.remaining_amount)}</Text>
                )}
              </View>
            </Pressable>
            {goal.completed ? null : (
              <View style={styles.actions}>
                <Button small variant="outline" icon="plus" title={t("goals.topUp")} onPress={() => setTopping(goal)} />
              </View>
            )}
          </Card>
        ))
      )}
      {editing ? (
        <GoalSheet key={editing === "new" ? "new" : editing.id} goal={editing === "new" ? null : editing} onClose={() => setEditing(null)} />
      ) : null}
      {topping ? <TopUpSheet key={topping.id} goal={topping} onClose={() => setTopping(null)} /> : null}
    </Screen>
  )
}

/** "Достигнута", "Осталось 12 дней", "Срок прошёл" or the plain date. */
function Deadline({ goal }: { goal: Goal }) {
  const { t } = useTranslation()
  const large = useLargeText()
  const time = goalTime(goal)
  if (time.kind === "completed") return <Text variant="small" tone="income">{t("goals.completed")}</Text>
  if (time.kind === "open") return <Text variant="small" tone="muted">{t("goals.noDeadline")}</Text>
  return (
    <Text variant="small" tone={time.kind === "overdue" ? "expense" : "muted"} numberOfLines={large ? undefined : 1}>
      {formatDay(time.deadline, { year: true })} · {time.kind === "overdue" ? t("goals.overdue") : t("goals.daysLeft", { count: time.days })}
    </Text>
  )
}

function GoalSheet({ goal, onClose }: { goal: Goal | null; onClose: () => void }) {
  const { t } = useTranslation()
  const colors = usePalette()
  const toast = useToast()
  const { problem, failed, clear } = useFormProblem()
  const [name, setName] = useState(goal?.name ?? "")
  const [target, setTarget] = useState(goal ? String(goal.target_amount) : "")
  const [current, setCurrent] = useState(goal ? String(goal.current_amount) : "")
  const [deadline, setDeadline] = useState<string | null>(goal?.deadline ?? null)
  const [color, setColor] = useState<string>(goal?.color ?? swatches[8])
  const [icon, setIcon] = useState(goal?.icon ?? "target")
  const dirty = useDirty([name, target, current, deadline, color, icon])
  const create = $api.useMutation("post", "/goals")
  const update = $api.useMutation("patch", "/goals/{id}")
  const remove = $api.useMutation("delete", "/goals/{id}")
  const ready = name.trim().length > 0 && Number(target) > 0

  const done = (message: string) => {
    invalidateList("/goals")
    toast(message)
    onClose()
  }

  function save() {
    clear()
    if (!ready) return
    const body = {
      goal: {
        name: name.trim(), target_amount: Number(target), current_amount: Number(current) || 0,
        deadline, color, icon, currency: "KZT" as const,
      },
    }
    if (goal) {
      update.mutate({ params: { path: { id: goal.id } }, body }, { onSuccess: () => done(t("goals.saved")), onError: failed })
    } else {
      create.mutate({ body }, { onSuccess: () => done(t("goals.created")), onError: failed })
    }
  }

  async function destroy() {
    clear()
    if (!goal) return
    if (!(await confirm(t("common.delete"), t("goals.deleteConfirm"), t("common.delete"), t("common.cancel")))) return
    remove.mutate({ params: { path: { id: goal.id } } }, { onSuccess: () => done(t("goals.deleted")), onError: failed })
  }

  return (
    <Sheet
      visible
      onClose={onClose}
      title={goal ? t("goals.edit") : t("goals.new")}
      problem={problem}
      dirty={dirty}
      footer={
        <>
          <Button title={t("common.save")} onPress={save} loading={create.isPending || update.isPending} disabled={!ready} />
          {goal ? <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} /> : null}
        </>
      }
    >
      <Field label={t("goals.name")} value={name} onChangeText={setName} maxLength={100} autoFocus={!goal} />
      <Field
        label={`${t("goals.target")}, ₸`}
        value={target}
        onChangeText={(text) => setTarget(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
      />
      <Field
        label={`${t("goals.current")}, ₸`}
        value={current}
        onChangeText={(text) => setCurrent(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
      />
      <Segmented
        stretch
        value={deadline ? "date" : "none"}
        onChange={(v) => setDeadline(v === "none" ? null : deadline ?? today())}
        options={[
          { value: "none", label: t("goals.noDeadline") },
          { value: "date", label: t("goals.deadline") },
        ]}
      />
      {deadline ? <DateField label={t("goals.deadline")} value={deadline} onChange={setDeadline} /> : null}
      <ColorPicker label={t("categories.color")} value={color} onChange={setColor} />
      <IconPicker label={t("categories.icon")} value={icon} color={color} onChange={setIcon} icons={GOAL_ICONS} />
      <View style={[styles.preview, { borderColor: colors.line }]}>
        <DataIcon name={icon} color={color} />
        <Text weight="500">{name.trim() || t("goals.name")}</Text>
      </View>
    </Sheet>
  )
}

function TopUpSheet({ goal, onClose }: { goal: Goal; onClose: () => void }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, failedWith, clear } = useFormProblem()
  const [amount, setAmount] = useState("")
  const topUp = $api.useMutation("post", "/goals/{id}/add_amount")
  const ready = Number(amount) > 0

  function save() {
    if (!ready) return
    clear()
    topUp.mutate(
      { params: { path: { id: goal.id } }, body: { amount: Number(amount) } },
      {
        onSuccess: () => { invalidateList("/goals"); toast(t("goals.toppedUp")); onClose() },
        onError: (error) => failedWith(error, t("transfer.invalidAmount")),
      },
    )
  }

  return (
    <Sheet
      visible
      onClose={onClose}
      title={goal.name}
      problem={problem}
      dirty={amount !== ""}
      footer={<Button icon="plus" title={t("goals.topUp")} onPress={save} loading={topUp.isPending} disabled={!ready} />}
    >
      <Field
        big
        label={`${t("goals.topUpAmount")}, ₸`}
        value={amount}
        onChangeText={(text) => setAmount(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
        autoFocus
        hint={`${t("analytics.remaining")}: ${formatMoney(goal.remaining_amount)}`}
      />
    </Sheet>
  )
}

const styles = StyleSheet.create({
  goal: { padding: space[4], gap: space[2], borderRadius: 12 },
  head: { flexDirection: "row", alignItems: "center", gap: space[3] },
  grow: { flex: 1, minWidth: 0 },
  foot: { flexDirection: "row", justifyContent: "space-between", flexWrap: "wrap", gap: space[2] },
  actions: { flexDirection: "row", paddingHorizontal: space[4], paddingBottom: space[4] },
  preview: { flexDirection: "row", alignItems: "center", gap: space[3], borderWidth: 1, borderRadius: 10, padding: space[3] },
})
