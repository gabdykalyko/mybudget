import Feather from "@expo/vector-icons/Feather"
import { Pressable, StyleSheet, View } from "react-native"

import { space, swatches, usePalette } from "../lib/theme"
import { Text } from "./Text"

/** One of the design's data colours (design/tokens.json "swatch"). */
export function ColorPicker({
  label, value, onChange,
}: { label: string; value: string; onChange: (hex: string) => void }) {
  const colors = usePalette()
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <View style={styles.grid} accessibilityRole="radiogroup" accessibilityLabel={label}>
        {swatches.map((hex) => {
          const on = hex.toLowerCase() === value.toLowerCase()
          return (
            <Pressable
              key={hex}
              accessibilityRole="radio"
              accessibilityState={{ checked: on }}
              accessibilityLabel={hex}
              onPress={() => onChange(hex)}
              style={[styles.swatch, { backgroundColor: hex, borderColor: on ? colors.text : "transparent" }]}
            >
              {on ? <Feather name="check" size={18} color="#FFFFFF" /> : null}
            </Pressable>
          )
        })}
      </View>
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { gap: space[2] },
  grid: { flexDirection: "row", flexWrap: "wrap", gap: space[2] },
  swatch: { width: 40, height: 40, borderRadius: 20, borderWidth: 3, alignItems: "center", justifyContent: "center" },
})
