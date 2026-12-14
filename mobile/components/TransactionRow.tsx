import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import type { Transaction } from "../lib/client"
import { formatDay, formatMoney } from "../lib/format"
import { space, usePalette } from "../lib/theme"
import { DataIcon } from "./DataIcon"
import { Text } from "./Text"

/** One operation in a list: its category, account and description or date,
 *  and the amount with its sign (and the cashback on an expense). */
export function TransactionRow({ item, onPress }: { item: Transaction; onPress?: () => void }) {
  const { t } = useTranslation()
  const colors = usePalette()
  const income = item.transaction_type === "income"
  const amount = Number(item.converted_amount ?? item.amount)
  const cashback = Number(item.cashback_amount ?? 0)
  const detail = [item.account?.name, item.description || formatDay(item.transaction_date)].filter(Boolean).join(" · ")
  return (
    <Pressable
      disabled={!onPress}
      onPress={onPress}
      accessibilityRole={onPress ? "button" : undefined}
      style={({ pressed }) => [styles.row, pressed && { backgroundColor: colors.surface2 }]}
    >
      <DataIcon name={item.category?.icon} color={item.category?.color} />
      <View style={styles.grow}>
        <Text weight="500" numberOfLines={1}>{item.category?.name ?? t("common.noCategory")}</Text>
        <Text variant="small" tone="muted" numberOfLines={1}>{detail}</Text>
      </View>
      <View style={styles.amount}>
        <Text weight="600" tone={income ? "income" : "expense"}>
          {formatMoney(income ? amount : -amount, { sign: true })}
        </Text>
        {cashback > 0 ? (
          <Text variant="caption" tone="income">{t("transactions.cashback")} {formatMoney(cashback, { sign: true })}</Text>
        ) : null}
      </View>
    </Pressable>
  )
}

const styles = StyleSheet.create({
  row: { flexDirection: "row", alignItems: "center", gap: space[3], paddingVertical: space[3], paddingHorizontal: space[4], minHeight: 56 },
  grow: { flex: 1, minWidth: 0 },
  amount: { alignItems: "flex-end" },
})
