import { Pressable, StyleSheet, View } from "react-native"

import { tick } from "../lib/haptics"
import { useLargeText } from "../lib/layout"
import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

/** A choice of a few options side by side (expense / income, all); one
 *  under another at the large text sizes. */
export function Segmented<T extends string>({
  value, options, onChange, stretch,
}: {
  value: T
  options: { value: T; label: string }[]
  onChange: (value: T) => void
  stretch?: boolean
}) {
  const colors = usePalette()
  const large = useLargeText()
  return (
    <View
      accessibilityRole="tablist"
      style={[styles.wrap, { backgroundColor: colors.surface2 }, stretch && styles.stretch, large && styles.stacked]}
    >
      {options.map((option) => {
        const on = option.value === value
        return (
          <Pressable
            key={option.value}
            accessibilityRole="tab"
            accessibilityState={{ selected: on }}
            onPress={() => { if (!on) tick(); onChange(option.value) }}
            style={[styles.item, stretch && !large && styles.itemStretch, on && { backgroundColor: colors.surface, borderColor: colors.line }]}
          >
            <Text variant="small" weight={on ? "600" : "500"} tone={on ? "text" : "muted"}>{option.label}</Text>
          </Pressable>
        )
      })}
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { flexDirection: "row", borderRadius: radius.md, padding: 3, alignSelf: "flex-start" },
  stretch: { alignSelf: "stretch" },
  item: {
    minHeight: 38, paddingHorizontal: space[3], borderRadius: radius.sm, alignItems: "center",
    justifyContent: "center", borderWidth: 1, borderColor: "transparent",
  },
  itemStretch: { flex: 1 },
  stacked: { flexDirection: "column", alignSelf: "stretch" },
})
