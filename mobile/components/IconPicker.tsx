import { Pressable, StyleSheet, View } from "react-native"

import { radius, space, usePalette } from "../lib/theme"
import { CATEGORY_ICONS, DataIcon } from "./DataIcon"
import { Text } from "./Text"

/** One of the icons offered for a category (or, given `icons`, a goal), shown in its colour. */
export function IconPicker({
  label, value, color, onChange, icons = CATEGORY_ICONS,
}: { label: string; value: string; color: string; onChange: (icon: string) => void; icons?: readonly string[] }) {
  const colors = usePalette()
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <View style={styles.grid} accessibilityRole="radiogroup" accessibilityLabel={label}>
        {icons.map((icon) => {
          const on = icon === value
          return (
            <Pressable
              key={icon}
              accessibilityRole="radio"
              accessibilityState={{ checked: on }}
              accessibilityLabel={icon}
              onPress={() => onChange(icon)}
              style={[styles.cell, { borderColor: on ? colors.accent : "transparent", backgroundColor: on ? colors.accentSoft : "transparent" }]}
            >
              <DataIcon name={icon} color={on ? color : colors.muted} size={36} />
            </Pressable>
          )
        })}
      </View>
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { gap: space[2] },
  grid: { flexDirection: "row", flexWrap: "wrap", gap: space[1] },
  cell: { width: 48, height: 48, borderRadius: radius.md, borderWidth: 2, alignItems: "center", justifyContent: "center" },
})
