import { StyleSheet, TextInput, View, type TextInputProps } from "react-native"

import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

/** A labelled text input in the theme, 44 px tall. */
export function Field({ label, hint, style, big, ...props }: TextInputProps & { label: string; hint?: string; big?: boolean }) {
  const colors = usePalette()
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <TextInput
        accessibilityLabel={label}
        placeholderTextColor={colors.muted}
        {...props}
        style={[
          styles.input,
          big && styles.big,
          { color: colors.text, backgroundColor: colors.surface, borderColor: colors.line },
          style,
        ]}
      />
      {hint ? <Text variant="caption" tone="muted">{hint}</Text> : null}
    </View>
  )
}

/** Only digits and one decimal separator, as a person types an amount; a
 *  comma counts as the point (a Kazakh or Russian keyboard). */
export function cleanAmount(text: string): string {
  const normalized = text.replace(",", ".").replace(/[^\d.]/g, "")
  const [whole, ...rest] = normalized.split(".")
  return rest.length ? `${whole}.${rest.join("").slice(0, 2)}` : whole
}

const styles = StyleSheet.create({
  wrap: { gap: space[1] },
  input: {
    minHeight: 44,
    borderWidth: 1,
    borderRadius: radius.md,
    paddingHorizontal: space[3],
    paddingVertical: space[2],
    fontSize: 16,
  },
  big: { fontSize: 26, fontWeight: "700", minHeight: 56 },
})
