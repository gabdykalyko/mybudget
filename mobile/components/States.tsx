import Feather from "@expo/vector-icons/Feather"
import type { ComponentProps, ReactNode } from "react"
import { ActivityIndicator, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { isOffline } from "../lib/failure"
import { space, usePalette } from "../lib/theme"
import { Button } from "./Button"
import { Text } from "./Text"

/** Loading, failed (with a retry) or empty, in one place per list. */
export function Loading() {
  const colors = usePalette()
  return (
    <View style={styles.center}>
      <ActivityIndicator color={colors.muted} />
    </View>
  )
}

export function Failed({ onRetry, error }: { onRetry: () => void; error?: unknown }) {
  const { t } = useTranslation()
  return (
    <View style={styles.center}>
      <Text tone="muted" style={styles.text}>{t(isOffline(error) ? "errors.noConnection" : "errors.generic")}</Text>
      <Button small variant="outline" icon="refresh-cw" title={t("common.retry")} onPress={onRetry} />
    </View>
  )
}

export function Empty({
  icon = "inbox", title, hint, action,
}: { icon?: ComponentProps<typeof Feather>["name"]; title: string; hint?: string; action?: ReactNode }) {
  const colors = usePalette()
  return (
    <View style={styles.center}>
      <Feather name={icon} size={32} color={colors.muted} />
      <Text weight="600" style={styles.text}>{title}</Text>
      {hint ? <Text tone="muted" variant="small" style={styles.text}>{hint}</Text> : null}
      {action}
    </View>
  )
}

const styles = StyleSheet.create({
  center: { alignItems: "center", justifyContent: "center", paddingVertical: space[8], gap: space[2] },
  text: { textAlign: "center" },
})
