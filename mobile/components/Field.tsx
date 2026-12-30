import { StyleSheet, TextInput, View, type TextInputProps } from "react-native"
import { useTranslation } from "react-i18next"

import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

/** A labelled text input in the theme, 44 px tall. */
export function Field({ label, hint, error, style, big, ...props }: TextInputProps & { label: string; hint?: string; error?: string; big?: boolean }) {
  const colors = usePalette()
  const { i18n } = useTranslation()
  // An amount is kept with a point; Russian and Kazakh write it with a comma.
  const value = props.keyboardType === "decimal-pad" && props.value !== undefined
    ? showAmount(props.value, i18n.resolvedLanguage)
    : props.value
  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <TextInput
        accessibilityLabel={label}
        accessibilityHint={error}
        placeholderTextColor={colors.muted}
        {...props}
        value={value}
        style={[
          styles.input,
          big && styles.big,
          { color: colors.text, backgroundColor: colors.surface, borderColor: error ? colors.expense : colors.line },
          style,
        ]}
      />
      {hint ? <Text variant="caption" tone="muted">{hint}</Text> : null}
      {error ? <Text variant="caption" tone="expense">{error}</Text> : null}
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

/** A typed amount as the language writes it: "1500,5" in Russian and Kazakh. */
export function showAmount(value: string, language: string | undefined): string {
  return language === "en" ? value : value.replace(".", ",")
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
