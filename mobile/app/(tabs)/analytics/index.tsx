import Feather from "@expo/vector-icons/Feather"
import { router } from "expo-router"
import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button } from "../../../components/Button"
import { Card } from "../../../components/Card"
import { Bars } from "../../../components/charts/Bars"
import { Donut } from "../../../components/charts/Donut"
import { DataIcon } from "../../../components/DataIcon"
import { RangeFilter } from "../../../components/RangeFilter"
import { Screen } from "../../../components/Screen"
import { Segmented } from "../../../components/Segmented"
import { Select } from "../../../components/Select"
import { Empty, Failed, Loading } from "../../../components/States"
import { Text } from "../../../components/Text"
import { groupCategories, monthlyAverages, rateTone, savingsRate } from "../../../lib/analytics"
import { $api, type Kind } from "../../../lib/client"
import type { Range } from "../../../lib/dates"
import { formatMoney, formatMonth } from "../../../lib/format"
import { usedPercent } from "../../../lib/plans"
import { useLargeText, useWide } from "../../../lib/layout"
import { accountOptions } from "../../../lib/pickers"
import { radius, space, usePalette, type Palette } from "../../../lib/theme"

// web/'s analytics: the period's income, expense, savings and savings rate;
// monthly budgets against what was spent; where the money went by category
// (a ring and a breakdown); six months of income and expense; and the
// monthly averages over them.
export default function Analytics() {
  const { t } = useTranslation()
  const colors = usePalette()
  const wide = useWide()
  const large = useLargeText()
  const [type, setType] = useState<Kind>("expense")
  const [range, setRange] = useState<Range | null>(null)
  const [accountId, setAccountId] = useState(0)
  const [picked, setPicked] = useState<string | null>(null)
  const account = accountId ? { account_id: accountId } : {}

  const accounts = $api.useQuery("get", "/accounts")
  const budgets = $api.useQuery("get", "/budgets")
  const summary = $api.useQuery("get", "/analytics/summary", { params: { query: { ...(range ?? {}) } } })
  const byCategory = $api.useQuery("get", "/analytics/by_category", { params: { query: { type, ...account, ...(range ?? {}) } } })
  const byPeriod = $api.useQuery("get", "/analytics/by_period", { params: { query: { period: "monthly", months: 6, ...account } } })

  const refetch = () => Promise.all([summary.refetch(), byCategory.refetch(), byPeriod.refetch(), budgets.refetch()])
  const loading = summary.isLoading || byCategory.isLoading || byPeriod.isLoading
  const failed = [summary, byCategory, byPeriod].some((q) => q.isError && !q.data)

  const s = summary.data
  const rate = savingsRate(s)
  const total = Number(byCategory.data?.total ?? 0)
  const groups = groupCategories(byCategory.data?.data ?? [], total)
  // The slice tapped in the legend, while it is still among those shown.
  const chosen = groups.find((g) => g.id === picked)
  const periods = byPeriod.data ?? []
  const averages = monthlyAverages(periods)
  const monthly = (budgets.data ?? []).filter((b) => b.period === "monthly")
  const exceeded = monthly.filter((b) => b.exceeded).length

  return (
    <Screen wide refreshing={summary.isRefetching} onRefresh={refetch}>
      <View style={[styles.controls, wide && styles.controlsWide]}>
        <View style={wide ? styles.controlItem : undefined}>
          <Segmented
            stretch
            value={type}
            onChange={setType}
            options={[
              { value: "expense", label: t("analytics.expenses") },
              { value: "income", label: t("analytics.income") },
            ]}
          />
        </View>
        <RangeFilter value={range} onChange={setRange} />
        <View style={wide ? styles.controlItem : undefined}>
          <Select
            label={t("transactions.account")}
            value={accountId}
            onChange={setAccountId}
            options={[{ value: 0, label: t("transactions.allAccounts") }, ...accountOptions(accounts.data)]}
          />
        </View>
      </View>

      {loading ? <Loading /> : failed ? <Failed onRetry={refetch} error={summary.error ?? byCategory.error ?? byPeriod.error} /> : (
        <>
          <View style={styles.stats}>
            <Stat wide={wide} label={t("analytics.income")} hint={t("analytics.incomeTooltip")} tone="income"
              value={formatMoney(Number(s?.income ?? 0))} />
            <Stat wide={wide} label={t("analytics.expenses")} hint={t("analytics.expensesTooltip")} tone="expense"
              value={formatMoney(Number(s?.expense ?? 0))}
              extra={`${t("analytics.cashbackEarned")}: ${formatMoney(Number(s?.cashback ?? 0), { sign: true })}`} />
            <Stat wide={wide} label={t("analytics.savings")} hint={t("analytics.savingsTooltip")}
              tone={Number(s?.balance ?? 0) >= 0 ? "savings" : "expense"}
              value={formatMoney(Number(s?.balance ?? 0), { sign: true })} />
            <Stat wide={wide} label={t("analytics.savingsRate")} hint={t("analytics.savingsRateTooltip")} tone={rateTone(rate)}
              value={`${rate.toLocaleString("ru-RU", { maximumFractionDigits: 1 })}%`} />
          </View>

          {monthly.length > 0 ? (
            <Card
              title={t("analytics.budgetVsActual")}
              action={exceeded > 0 ? (
                <View style={[styles.badge, { backgroundColor: colors.expenseSoft }]}>
                  <Text variant="caption" tone="expense">{exceeded} {t("analytics.exceeded")}</Text>
                </View>
              ) : undefined}
            >
              <View style={styles.budgets}>
                {monthly.map((budget) => {
                  const share = usedPercent(budget)
                  const used = Math.min(100, share)
                  const over = Number(budget.spent_amount) - Number(budget.amount)
                  return (
                    <View key={budget.id} style={styles.budget}>
                      <View style={styles.between}>
                        <View style={styles.inline}>
                          <View style={[styles.swatch, { backgroundColor: budget.category.color }]} />
                          <Text weight="500" numberOfLines={large ? undefined : 1}>{budget.category.name}</Text>
                        </View>
                        <Text variant="small">
                          <Text variant="small" weight="600" tone={budget.exceeded ? "expense" : "text"}>{formatMoney(Number(budget.spent_amount))}</Text>
                          <Text variant="small" tone="muted"> / {formatMoney(Number(budget.amount))}</Text>
                        </Text>
                      </View>
                      <View
                        style={[styles.track, { backgroundColor: colors.surface2 }]}
                        accessibilityRole="progressbar"
                        accessibilityValue={{ min: 0, max: 100, now: Math.round(used) }}
                      >
                        <View style={[styles.fill, { width: `${used}%`, backgroundColor: budget.exceeded ? colors.expense : used >= 80 ? colors.warning : colors.income }]} />
                      </View>
                      <View style={styles.between}>
                        <Text variant="caption" tone="muted">{share}% {t("analytics.used")}</Text>
                        {budget.exceeded ? (
                          <Text variant="caption" tone="expense">{t("analytics.exceededBy")} {formatMoney(over)}</Text>
                        ) : (
                          <Text variant="caption" tone="muted">{t("analytics.remaining")}: {formatMoney(Number(budget.remaining_amount))}</Text>
                        )}
                      </View>
                    </View>
                  )
                })}
              </View>
              <Button small variant="outline" icon="edit-2" title={t("budgets.title")} onPress={() => router.push("/budgets")} style={styles.start} />
            </Card>
          ) : null}

          <View style={[styles.pair, wide && styles.pairWide]}>
            <Card title={t("analytics.byCategory")} style={wide ? styles.half : undefined}>
              {groups.length === 0 ? <Empty icon="pie-chart" title={t("analytics.noDataPeriod")} /> : (
                <View style={styles.donutWrap}>
                  <Donut
                    label={t("analytics.byCategory")}
                    center={formatMoney(chosen?.amount ?? total)}
                    selected={chosen?.id}
                    slices={groups.map((g) => ({ key: g.id, value: g.amount, color: g.color }))}
                  />
                  <View style={styles.legend}>
                    {groups.map((g) => (
                      <Pressable
                        key={g.id}
                        accessibilityRole="button"
                        accessibilityLabel={`${g.name}, ${g.percentage.toLocaleString("ru-RU")}%, ${formatMoney(g.amount)}`}
                        accessibilityState={{ selected: chosen?.id === g.id }}
                        onPress={() => setPicked(chosen?.id === g.id ? null : g.id)}
                        style={[styles.between, styles.legendRow, chosen?.id === g.id && { backgroundColor: colors.accentSoft }]}
                      >
                        <View style={styles.inline}>
                          <DataIcon name={g.icon} color={g.color} size={24} />
                          <Text variant="small" numberOfLines={large ? undefined : 1} style={styles.shrink}>{g.name}</Text>
                        </View>
                        <Text variant="small" tone="muted">{g.percentage.toLocaleString("ru-RU")}%</Text>
                      </Pressable>
                    ))}
                    <View style={[styles.between, styles.totalRow, { borderTopColor: colors.line }]}>
                      <Text variant="small" weight="600">{t("common.total")}</Text>
                      <Text variant="small" weight="600">{formatMoney(total)}</Text>
                    </View>
                  </View>
                </View>
              )}
            </Card>

            <Card title={t("analytics.categoryBreakdown")} padded={false} style={wide ? styles.half : undefined}>
              {groups.length === 0 ? <Empty icon="list" title={t("analytics.noDataPeriod")} /> : (
                <View style={styles.breakdown}>
                  {groups.map((g) => (
                    <View key={g.id}>
                      <View style={styles.groupRow}>
                        <DataIcon name={g.icon} color={g.color} size={32} />
                        <View style={styles.grow}>
                          <View style={styles.between}>
                            <Text weight="500" numberOfLines={large ? undefined : 1} style={styles.shrink}>{g.name}</Text>
                            <Text weight="600">{formatMoney(g.amount)}</Text>
                          </View>
                          <View style={[styles.track, styles.thin, { backgroundColor: colors.surface2 }]}>
                            <View style={[styles.fill, { width: `${Math.min(100, g.percentage)}%`, backgroundColor: g.color }]} />
                          </View>
                        </View>
                        <Text variant="caption" tone="muted" style={large ? undefined : styles.pct}>{g.percentage.toLocaleString("ru-RU")}%</Text>
                      </View>
                      {g.subcategories.map((sub) => (
                        <View key={sub.category_id} style={[styles.between, styles.subRow, large && styles.subRowLarge]}>
                          <View style={styles.inline}>
                            <View style={[styles.swatchSmall, { backgroundColor: sub.category_color }]} />
                            <Text variant="small" tone="muted" numberOfLines={large ? undefined : 1} style={styles.shrink}>{sub.category_name}</Text>
                          </View>
                          <Text variant="small" tone="muted">{formatMoney(Number(sub.amount))}</Text>
                        </View>
                      ))}
                    </View>
                  ))}
                </View>
              )}
            </Card>
          </View>

          <Card title={t("analytics.monthlyTrends")}>
            {periods.length === 0 ? <Empty icon="bar-chart-2" title={t("common.noData")} /> : (
              <Bars
                label={t("analytics.monthlyTrends")}
                groups={periods.map((p) => ({ key: p.period, label: formatMonth(p.period), values: [Number(p.income), Number(p.expense)] }))}
                series={[
                  { name: t("analytics.income"), color: colors.income },
                  { name: t("analytics.expenses"), color: colors.expense },
                ]}
              />
            )}
          </Card>

          {periods.length > 0 ? (
            <Card title={t("analytics.monthlyAverages")}>
              <View style={[styles.averages, wide && styles.averagesWide]}>
                <Average label={t("analytics.avgIncome")} value={averages.income} tone="income" />
                <Average label={t("analytics.avgExpense")} value={averages.expense} tone="expense" />
                <Average label={t("analytics.avgSavings")} value={averages.savings} tone={averages.savings >= 0 ? "savings" : "expense"} />
              </View>
            </Card>
          ) : null}
        </>
      )}
    </Screen>
  )
}

function Stat({
  label, hint, value, tone, extra, wide,
}: { label: string; hint: string; value: string; tone: keyof Palette; extra?: string; wide: boolean }) {
  const colors = usePalette()
  const large = useLargeText()
  const [open, setOpen] = useState(false)
  return (
    <Card style={[styles.stat, wide ? styles.statWide : large ? styles.statFull : styles.statPhone]}>
      <View style={styles.between}>
        <Text variant="small" tone="muted" weight="500" style={styles.shrink}>{label}</Text>
        {/* web/ showed these as tooltips on hover; a tap works everywhere. */}
        <Pressable
          accessibilityRole="button"
          accessibilityLabel={hint}
          accessibilityState={{ expanded: open }}
          style={styles.info}
          onPress={() => setOpen((v) => !v)}
        >
          <Feather name="info" size={14} color={colors.muted} />
        </Pressable>
      </View>
      <Text variant="h2" weight="700" numberOfLines={1} adjustsFontSizeToFit style={{ color: colors[tone] }}>{value}</Text>
      {extra ? <Text variant="caption" tone="income">{extra}</Text> : null}
      {open ? <Text variant="caption" tone="muted">{hint}</Text> : null}
    </Card>
  )
}

function Average({ label, value, tone }: { label: string; value: number; tone: "income" | "expense" | "savings" }) {
  const { t } = useTranslation()
  return (
    <View style={styles.average}>
      <Text variant="small" tone="muted">{label}</Text>
      <Text variant="h2" weight="700" tone={tone}>{formatMoney(value)}</Text>
      <Text variant="caption" tone="muted">{t("analytics.perMonth")}</Text>
    </View>
  )
}

const styles = StyleSheet.create({
  controls: { gap: space[3] },
  controlsWide: { flexDirection: "row", alignItems: "flex-end", flexWrap: "wrap" },
  controlItem: { flexGrow: 1, flexBasis: 220 },
  stats: { flexDirection: "row", flexWrap: "wrap", gap: space[3] },
  stat: { gap: space[1] },
  statPhone: { flexBasis: "47%", flexGrow: 1 },
  // 44 pt for a finger, without making the card taller.
  info: { width: 44, height: 44, margin: -15, alignItems: "center", justifyContent: "center" },
  statFull: { flexBasis: "100%" },
  statWide: { flexBasis: "22%", flexGrow: 1 },
  between: { flexDirection: "row", flexWrap: "wrap", justifyContent: "space-between", alignItems: "center", gap: space[2] },
  inline: { flexDirection: "row", alignItems: "center", gap: space[2], flexShrink: 1 },
  shrink: { flexShrink: 1 },
  grow: { flex: 1, minWidth: 0, gap: space[1] },
  badge: { borderRadius: radius.pill, paddingHorizontal: space[2], paddingVertical: 2 },
  budgets: { gap: space[4] },
  start: { alignSelf: "flex-start", marginTop: space[4] },
  budget: { gap: space[1] },
  swatch: { width: 12, height: 12, borderRadius: 6 },
  swatchSmall: { width: 8, height: 8, borderRadius: 4 },
  track: { height: 8, borderRadius: 4, overflow: "hidden" },
  thin: { height: 4 },
  fill: { height: "100%", borderRadius: 4 },
  pair: { gap: space[4] },
  pairWide: { flexDirection: "row", alignItems: "flex-start" },
  half: { flex: 1 },
  donutWrap: { alignItems: "center", gap: space[4] },
  legend: { alignSelf: "stretch", gap: space[2] },
  legendRow: { minHeight: 36, borderRadius: radius.sm, paddingHorizontal: space[1] },
  totalRow: { borderTopWidth: 1, paddingTop: space[2] },
  breakdown: { paddingVertical: space[2] },
  groupRow: { flexDirection: "row", alignItems: "center", gap: space[3], paddingHorizontal: space[4], paddingVertical: space[2] },
  pct: { width: 44, textAlign: "right" },
  subRow: { paddingLeft: space[4] + 32 + space[3], paddingRight: space[4] + 44 + space[3], paddingVertical: 2 },
  subRowLarge: { paddingRight: space[4] },
  averages: { gap: space[3] },
  averagesWide: { flexDirection: "row" },
  average: { flex: 1, gap: 2 },
})
