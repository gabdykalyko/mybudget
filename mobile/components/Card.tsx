import { StyleSheet, View, type ViewProps } from "react-native"

import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

/** A surface on the page, with an optional title row. */
export function Card({
  title, action, style, children, padded = true, ...props
}: ViewProps & { title?: string; action?: React.ReactNode; padded?: boolean }) {
  const colors = usePalette()
  return (
    <View
      {...props}
      style={[styles.card, { backgroundColor: colors.surface, borderColor: colors.line }, padded && styles.padded, style]}
    >
      {title || action ? (
        <View style={[styles.head, !padded && styles.headPadded]}>
          {title ? <Text variant="h2" style={styles.title}>{title}</Text> : <View />}
          {action}
        </View>
      ) : null}
      {children}
    </View>
  )
}

const styles = StyleSheet.create({
  card: { borderRadius: radius.lg, borderWidth: 1 },
  padded: { padding: space[4] },
  head: { flexDirection: "row", alignItems: "center", justifyContent: "space-between", marginBottom: space[3], gap: space[2] },
  headPadded: { paddingHorizontal: space[4], paddingTop: space[4] },
  title: { flexShrink: 1 },
})
