import Feather from "@expo/vector-icons/Feather"
import { router } from "expo-router"
import { StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button } from "../../../components/Button"
import { Card } from "../../../components/Card"
import { Screen } from "../../../components/Screen"
import { Empty, Failed, Loading } from "../../../components/States"
import { Text } from "../../../components/Text"
import { TransactionRow } from "../../../components/TransactionRow"
import { $api } from "../../../lib/client"
import { formatMoney } from "../../../lib/format"
import { useLargeText, useWide } from "../../../lib/layout"
import { space, usePalette, type Palette } from "../../../lib/theme"

// The money at a glance, as web/ showed it: the balance across all accounts,
// this month's income and expense, and the last operations.
export default function Dashboard() {
  const { t } = useTranslation()
  const wide = useWide()
  const large = useLargeText()
  const { data, isLoading, error, refetch, isRefetching } = $api.useQuery("get", "/analytics/dashboard")

  return (
    <Screen wide refreshing={isRefetching} onRefresh={refetch}>
      {isLoading ? <Loading /> : !data ? <Failed onRetry={refetch} error={error} /> : (
        <>
          <View style={[styles.stats, wide && styles.statsWide]}>
            <Stat label={t("dashboard.totalBalance")} value={data.balance.balance} icon="credit-card" tone="text" />
            <Stat label={t("dashboard.income")} hint={t("dashboard.thisMonth")} value={data.this_month.income} icon="trending-up" tone="income" />
            <Stat label={t("dashboard.expense")} hint={t("dashboard.thisMonth")} value={data.this_month.expense} icon="trending-down" tone="expense" />
          </View>

          <View style={[styles.actions, large && styles.actionsStacked]}>
            <Button
              style={large ? undefined : styles.grow}
              variant="outline"
              icon="plus"
              title={t("dashboard.addIncome")}
              onPress={() => router.push({ pathname: "/transaction/new", params: { type: "income" } })}
            />
            <Button
              style={large ? undefined : styles.grow}
              icon="plus"
              title={t("dashboard.addExpense")}
              onPress={() => router.push({ pathname: "/transaction/new", params: { type: "expense" } })}
            />
          </View>

          <Card
            title={t("dashboard.recentTransactions")}
            padded={false}
            action={<Button small variant="ghost" iconRight="chevron-right" title={t("dashboard.seeAll")} onPress={() => router.navigate("/transactions")} />}
          >
            {data.recent_transactions.length === 0 ? (
              <Empty icon="list" title={t("dashboard.noTransactions")} hint={t("dashboard.addFirst")} />
            ) : (
              <View style={styles.list}>
                {data.recent_transactions.slice(0, 5).map((item) => <TransactionRow key={item.id} item={item} />)}
              </View>
            )}
          </Card>
        </>
      )}
    </Screen>
  )
}

function Stat({
  label, hint, value, icon, tone,
}: {
  label: string
  hint?: string
  value: number
  icon: "credit-card" | "trending-up" | "trending-down"
  tone: keyof Palette & ("text" | "income" | "expense")
}) {
  const colors = usePalette()
  const signed = tone === "expense" ? -value : value
  return (
    <Card style={styles.stat}>
      <View style={styles.statHead}>
        <Text variant="small" tone="muted" weight="500">{label}</Text>
        <Feather name={icon} size={16} color={colors[tone === "text" ? "muted" : tone]} />
      </View>
      <Text variant="h1" tone={tone} numberOfLines={1} adjustsFontSizeToFit>
        {formatMoney(signed, { sign: tone === "income" })}
      </Text>
      {hint ? <Text variant="caption" tone="muted">{hint}</Text> : null}
    </Card>
  )
}

const styles = StyleSheet.create({
  stats: { gap: space[3] },
  statsWide: { flexDirection: "row" },
  stat: { flex: 1, gap: space[1] },
  statHead: { flexDirection: "row", justifyContent: "space-between", alignItems: "center" },
  list: { paddingBottom: space[2] },
  actions: { flexDirection: "row", gap: space[3] },
  actionsStacked: { flexDirection: "column" },
  grow: { flex: 1 },
})
