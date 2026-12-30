import Feather from "@expo/vector-icons/Feather"
import { useState, type ReactNode } from "react"
import { Pressable, StyleSheet, View } from "react-native"

import { useLargeText } from "../lib/layout"
import { radius, space, usePalette } from "../lib/theme"
import { Sheet } from "./Sheet"
import { Text } from "./Text"

export interface Option<T extends string | number> {
  value: T
  label: string
  hint?: string
  icon?: ReactNode
  /** Indented under the option before it (a subcategory under its parent). */
  nested?: boolean
}

/** A labelled field that opens a list to pick one value from. */
export function Select<T extends string | number>({
  label, value, options, onChange, placeholder, error,
}: {
  label: string
  value: T | null | undefined
  options: Option<T>[]
  onChange: (value: T) => void
  placeholder?: string
  error?: string
}) {
  const colors = usePalette()
  const [open, setOpen] = useState(false)
  const large = useLargeText()
  const current = options.find((o) => o.value === value)
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        accessibilityHint={error}
        accessibilityValue={{ text: current?.label ?? placeholder ?? "" }}
        onPress={() => setOpen(true)}
        style={[styles.field, { backgroundColor: colors.surface, borderColor: error ? colors.expense : colors.line }]}
      >
        {current?.icon}
        <Text style={styles.grow} tone={current ? "text" : "muted"} numberOfLines={large ? undefined : 1}>
          {current?.label ?? placeholder ?? ""}
        </Text>
        <Feather name="chevron-down" size={18} color={colors.muted} />
      </Pressable>
      {error ? <Text variant="caption" tone="expense">{error}</Text> : null}
      <Sheet visible={open} onClose={() => setOpen(false)} title={label}>
        <View>
          {options.map((option) => {
            const on = option.value === value
            return (
              <Pressable
                key={String(option.value)}
                accessibilityRole="button"
                accessibilityLabel={option.hint ? `${option.label}, ${option.hint}` : option.label}
                accessibilityState={{ selected: on }}
                onPress={() => { onChange(option.value); setOpen(false) }}
                style={({ pressed }) => [
                  styles.option,
                  option.nested && styles.nested,
                  { backgroundColor: on ? colors.accentSoft : pressed ? colors.surface2 : "transparent" },
                ]}
              >
                {option.icon}
                <View style={styles.grow}>
                  <Text weight={on ? "600" : "400"}>{option.label}</Text>
                  {option.hint ? <Text variant="small" tone="muted">{option.hint}</Text> : null}
                </View>
                {on ? <Feather name="check" size={18} color={colors.accent} /> : null}
              </Pressable>
            )
          })}
        </View>
      </Sheet>
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { gap: space[1] },
  field: {
    minHeight: 44, borderWidth: 1, borderRadius: radius.md, paddingHorizontal: space[3],
    flexDirection: "row", alignItems: "center", gap: space[2],
  },
  grow: { flex: 1 },
  option: {
    minHeight: 48, flexDirection: "row", alignItems: "center", gap: space[3],
    paddingHorizontal: space[3], paddingVertical: space[2], borderRadius: radius.md,
  },
  nested: { paddingLeft: space[8] },
})
