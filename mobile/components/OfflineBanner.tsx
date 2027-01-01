import Feather from "@expo/vector-icons/Feather"
import { useQueryClient, type QueryClient } from "@tanstack/react-query"
import { useCallback, useSyncExternalStore } from "react"
import { StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { useAuth } from "../lib/auth"
import { radius, space, usePalette } from "../lib/theme"
import { Button } from "./Button"
import { Text } from "./Text"

/** Some list on screen is what was read before: its refresh failed. */
export function showingSaved(client: QueryClient): boolean {
  return client.getQueryCache().getAll().some(
    (query) => query.getObserversCount() > 0 && query.state.status === "error" && query.state.data !== undefined,
  )
}

/** Says that what is below may be old, and offers to try again. */
export function OfflineBanner() {
  const { t } = useTranslation()
  const colors = usePalette()
  const client = useQueryClient()
  const { user, unreachable, refresh } = useAuth()
  const stale = useSyncExternalStore(
    useCallback((changed) => client.getQueryCache().subscribe(() => queueMicrotask(changed)), [client]),
    () => showingSaved(client),
  )
  if (!user || (!stale && !unreachable)) return null

  return (
    <View accessibilityRole="alert" style={[styles.banner, { backgroundColor: colors.surface2, borderColor: colors.line }]}>
      <Feather name="wifi-off" size={18} color={colors.muted} />
      <Text variant="small" style={styles.text}>{t("common.offline")}</Text>
      <Button small variant="ghost" title={t("common.retry")} onPress={() => { refresh(); client.refetchQueries({ type: "active" }) }} />
    </View>
  )
}

const styles = StyleSheet.create({
  banner: {
    flexDirection: "row", flexWrap: "wrap", alignItems: "center", gap: space[2],
    borderWidth: 1, borderRadius: radius.md, padding: space[3],
  },
  text: { flexGrow: 1, flexShrink: 1 },
})
