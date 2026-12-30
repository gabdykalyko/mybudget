import { ActivityIndicator, Pressable, StyleSheet, View, type StyleProp, type ViewStyle } from "react-native"
import Feather from "@expo/vector-icons/Feather"
import type { ComponentProps, ReactNode } from "react"

import { radius, space, usePalette, type Palette } from "../lib/theme"
import { Text } from "./Text"

type Variant = "primary" | "accent" | "outline" | "ghost" | "danger" | "telegram"

function colorsFor(variant: Variant, c: Palette) {
  switch (variant) {
    case "primary": return { bg: c.primary, fg: c.primaryInk, border: c.primary }
    case "accent": return { bg: c.accent, fg: c.accentInk, border: c.accent }
    case "outline": return { bg: c.surface, fg: c.text, border: c.line }
    case "ghost": return { bg: "transparent", fg: c.text, border: "transparent" }
    case "danger": return { bg: c.expense, fg: c.surface, border: c.expense }
    case "telegram": return { bg: c.telegram, fg: c.telegramInk, border: c.telegram }
  }
}

/** A button at least 44 px tall (STANDARDS §6), in one of the theme's styles. */
export function Button({
  title, onPress, variant = "primary", icon, iconRight, disabled, loading, small, style, accessibilityLabel, children,
}: {
  title?: string
  onPress?: () => void
  variant?: Variant
  icon?: ComponentProps<typeof Feather>["name"]
  iconRight?: ComponentProps<typeof Feather>["name"]
  disabled?: boolean
  loading?: boolean
  small?: boolean
  style?: StyleProp<ViewStyle>
  accessibilityLabel?: string
  children?: ReactNode
}) {
  const c = colorsFor(variant, usePalette())
  const inactive = disabled || loading
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel ?? title}
      accessibilityState={{ disabled: !!inactive, busy: !!loading }}
      onPress={onPress}
      disabled={inactive}
      style={({ pressed }) => [
        styles.base,
        small && styles.small,
        { backgroundColor: c.bg, borderColor: c.border, opacity: inactive ? 0.5 : pressed ? 0.85 : 1 },
        style,
      ]}
    >
      {loading ? <ActivityIndicator color={c.fg} /> : (
        <View style={styles.row}>
          {icon ? <Feather name={icon} size={small ? 16 : 18} color={c.fg} /> : null}
          {title ? <Text weight="600" style={[styles.title, { color: c.fg }]} variant={small ? "small" : "body"}>{title}</Text> : null}
          {children}
          {iconRight ? <Feather name={iconRight} size={small ? 16 : 18} color={c.fg} /> : null}
        </View>
      )}
    </Pressable>
  )
}

/** A round button with only an icon, still 44 px to the finger. */
export function IconButton({
  icon, onPress, label, tone, disabled,
}: {
  icon: ComponentProps<typeof Feather>["name"]
  onPress: () => void
  label: string
  tone?: keyof Palette
  disabled?: boolean
}) {
  const colors = usePalette()
  return (
    <Pressable
      accessibilityRole="button"
      accessibilityLabel={label}
      onPress={onPress}
      disabled={disabled}
      hitSlop={4}
      style={({ pressed }) => [styles.icon, { opacity: disabled ? 0.4 : pressed ? 0.6 : 1 }]}
    >
      <Feather name={icon} size={20} color={colors[tone ?? "muted"]} />
    </Pressable>
  )
}

const styles = StyleSheet.create({
  base: {
    minHeight: 44,
    paddingHorizontal: space[4],
    borderRadius: radius.md,
    borderWidth: 1,
    alignItems: "center",
    justifyContent: "center",
  },
  small: { minHeight: 36, paddingHorizontal: space[3] },
  row: { flexDirection: "row", alignItems: "center", gap: space[2] },
  title: { flexShrink: 1, textAlign: "center" },
  icon: { width: 44, height: 44, alignItems: "center", justifyContent: "center", borderRadius: radius.pill },
})
