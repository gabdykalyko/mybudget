import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { PRESETS, presetOf, presetRange, rangeLabel, type Range } from "../lib/dates"
import { today } from "../lib/format"
import { useLargeText } from "../lib/layout"
import { radius, space, usePalette } from "../lib/theme"
import { Button } from "./Button"
import { DateField } from "./DateField"
import { Sheet } from "./Sheet"
import { Text } from "./Text"

/** The period a list or a report covers: all time, a quick range (today,
 *  this week, this month, last month, this year) or two days by hand. */
export function RangeFilter({
  value, onChange, allowAll = true,
}: { value: Range | null; onChange: (range: Range | null) => void; allowAll?: boolean }) {
  const { t } = useTranslation()
  const colors = usePalette()
  const large = useLargeText()
  const [open, setOpen] = useState(false)
  const [from, setFrom] = useState(value?.start_date ?? presetRange("thisMonth").start_date)
  const [to, setTo] = useState(value?.end_date ?? today())
  const current = presetOf(value)

  const pick = (range: Range | null) => { onChange(range); setOpen(false) }

  return (
    <>
      <Button
        small
        variant="outline"
        icon="calendar"
        title={value ? rangeLabel(value) : t("dates.allTime")}
        onPress={() => {
          setFrom(value?.start_date ?? presetRange("thisMonth").start_date)
          setTo(value?.end_date ?? today())
          setOpen(true)
        }}
      />
      <Sheet visible={open} onClose={() => setOpen(false)} title={t("dates.period")}>
        <View style={styles.chips}>
          {allowAll ? (
            <Chip label={t("dates.allTime")} on={!value} onPress={() => pick(null)} colors={colors} />
          ) : null}
          {PRESETS.map((preset) => (
            <Chip
              key={preset}
              label={t(`dates.${preset}`)}
              on={current === preset}
              onPress={() => pick(presetRange(preset))}
              colors={colors}
            />
          ))}
        </View>
        <Text variant="small" weight="600" tone="muted">{t("dates.custom")}</Text>
        <View style={[styles.row, large && styles.stacked]}>
          <View style={large ? undefined : styles.grow}><DateField label={t("dates.from")} value={from} onChange={setFrom} /></View>
          <View style={large ? undefined : styles.grow}><DateField label={t("dates.to")} value={to} onChange={setTo} /></View>
        </View>
        <Button
          title={t("dates.apply")}
          disabled={from > to}
          onPress={() => pick({ start_date: from, end_date: to })}
        />
      </Sheet>
    </>
  )
}

function Chip({
  label, on, onPress, colors,
}: { label: string; on: boolean; onPress: () => void; colors: ReturnType<typeof usePalette> }) {
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityState={{ selected: on }}
      onPress={onPress}
      style={[
        styles.chip,
        { borderColor: on ? colors.accent : colors.line, backgroundColor: on ? colors.accentSoft : colors.surface },
      ]}
    >
      <Text variant="small" weight={on ? "600" : "500"} style={on ? { color: colors.accent } : undefined}>{label}</Text>
    </Pressable>
  )
}

const styles = StyleSheet.create({
  chips: { flexDirection: "row", flexWrap: "wrap", gap: space[2] },
  chip: { minHeight: 40, paddingHorizontal: space[3], borderRadius: radius.pill, borderWidth: 1, justifyContent: "center" },
  row: { flexDirection: "row", gap: space[3] },
  stacked: { flexDirection: "column" },
  grow: { flex: 1 },
})
