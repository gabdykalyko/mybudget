import { StyleSheet, View } from "react-native"

import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

// The web build's day: the browser's own date input. The phone's picker
// (@react-native-community/datetimepicker) renders nothing on the web.
export function DateField({
  label, value, onChange, max,
}: { label: string; value: string; onChange: (day: string) => void; max?: string }) {
  const colors = usePalette()
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <input
        type="date"
        aria-label={label}
        value={value}
        max={max}
        required
        onChange={(e) => { if (e.target.value) onChange(e.target.value) }}
        style={{
          minHeight: 44,
          boxSizing: "border-box",
          border: `1px solid ${colors.line}`,
          borderRadius: radius.md,
          padding: "10px 12px",
          background: colors.surface,
          color: colors.text,
          font: "inherit",
          fontSize: 16,
          colorScheme: "light dark",
        }}
      />
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { gap: space[1] },
})
