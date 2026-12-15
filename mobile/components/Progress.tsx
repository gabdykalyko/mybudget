import { StyleSheet, View } from "react-native"

import { usePalette } from "../lib/theme"

/** A thin bar filled to `percent` (0–100) in `color`; read aloud as a
 *  progress bar with its label. */
export function Progress({ percent, color, label }: { percent: number; color: string; label: string }) {
  const colors = usePalette()
  const now = Math.max(0, Math.min(100, Math.round(percent)))
  return (
    <View
      accessibilityRole="progressbar"
      accessibilityLabel={label}
      accessibilityValue={{ min: 0, max: 100, now }}
      style={[styles.track, { backgroundColor: colors.surface2 }]}
    >
      <View style={[styles.fill, { width: `${now}%`, backgroundColor: color }]} />
    </View>
  )
}

const styles = StyleSheet.create({
  track: { height: 8, borderRadius: 4, overflow: "hidden" },
  fill: { height: "100%", borderRadius: 4 },
})
