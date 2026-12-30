import { RefreshControl, ScrollView, StyleSheet, View, type ScrollViewProps } from "react-native"
import { useSafeAreaInsets } from "react-native-safe-area-context"
import type { ReactNode } from "react"

import { space, usePalette } from "../lib/theme"

/** A screen's scrolling page: the theme's background, room for the tab bar,
 *  and a readable column on a wide screen (1280 px) instead of lines that
 *  run across it. `wide` lets dashboards use more of it. */
export function Screen({
  children, refreshing, onRefresh, wide, header, ...props
}: ScrollViewProps & { refreshing?: boolean; onRefresh?: () => void; wide?: boolean; header?: ReactNode }) {
  const colors = usePalette()
  const insets = useSafeAreaInsets()
  return (
    <ScrollView
      {...props}
      style={{ backgroundColor: colors.bg }}
      contentContainerStyle={[styles.content, { paddingBottom: space[8] + insets.bottom }]}
      keyboardShouldPersistTaps="handled"
      keyboardDismissMode="on-drag"
      refreshControl={onRefresh ? <RefreshControl refreshing={!!refreshing} onRefresh={onRefresh} /> : undefined}
    >
      <View style={[styles.column, { maxWidth: wide ? 1100 : 720 }]}>
        {header}
        {children}
      </View>
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  content: { padding: space[4], flexGrow: 1 },
  column: { width: "100%", alignSelf: "center", gap: space[4] },
})
