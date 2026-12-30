import { StyleSheet, View } from "react-native"
import Svg, { Circle, G, Path } from "react-native-svg"

import { usePalette } from "../../lib/theme"
import { Text } from "../Text"

export interface Slice {
  key: string
  value: number
  color: string
}

/** The SVG path of a ring segment from angle a0 to a1 (radians, 0 at 12 o'clock). */
function arc(cx: number, cy: number, r: number, inner: number, a0: number, a1: number): string {
  const p = (radius: number, a: number) => [cx + radius * Math.sin(a), cy - radius * Math.cos(a)]
  const large = a1 - a0 > Math.PI ? 1 : 0
  const [x0, y0] = p(r, a0)
  const [x1, y1] = p(r, a1)
  const [x2, y2] = p(inner, a1)
  const [x3, y3] = p(inner, a0)
  return `M${x0} ${y0} A${r} ${r} 0 ${large} 1 ${x1} ${y1} L${x2} ${y2} A${inner} ${inner} 0 ${large} 0 ${x3} ${y3} Z`
}

/** web/'s pie by category, as a ring with the total in the middle. */
export function Donut({
  slices, size = 200, center, label, selected,
}: { slices: Slice[]; size?: number; center?: string; label: string; selected?: string | null }) {
  const colors = usePalette()
  const total = slices.reduce((sum, s) => sum + Math.max(0, s.value), 0)
  const r = size / 2
  const inner = r * 0.62
  const gap = slices.length > 1 ? 0.012 : 0
  // Where each slice starts and how far it sweeps, worked out before drawing.
  const arcs = slices.reduce<{ slice: Slice; a0: number; sweep: number }[]>((acc, slice) => {
    const prev = acc[acc.length - 1]
    const a0 = prev ? prev.a0 + prev.sweep : 0
    const sweep = total > 0 ? (Math.max(0, slice.value) / total) * Math.PI * 2 : 0
    return [...acc, { slice, a0, sweep }]
  }, [])

  return (
    <View style={{ width: size, height: size }} accessibilityRole="image" accessibilityLabel={label}>
      <Svg width={size} height={size}>
        {total <= 0 ? (
          <Circle cx={r} cy={r} r={(r + inner) / 2} stroke={colors.surface2} strokeWidth={r - inner} fill="none" />
        ) : slices.length === 1 ? (
          <Circle cx={r} cy={r} r={(r + inner) / 2} stroke={slices[0].color} strokeWidth={r - inner} fill="none" />
        ) : (
          <G>
            {arcs.map(({ slice, a0, sweep }) => {
              if (sweep <= gap) return null
              // A chosen slice stays solid, the rest fade: it is found by
              // place, not by telling one colour from another.
              const opacity = selected && selected !== slice.key ? 0.2 : 1
              return <Path key={slice.key} d={arc(r, r, r, inner, a0 + gap / 2, a0 + sweep - gap / 2)} fill={slice.color} fillOpacity={opacity} />
            })}
          </G>
        )}
      </Svg>
      {center ? (
        <View style={[StyleSheet.absoluteFill, styles.center]} pointerEvents="none">
          <Text weight="700" numberOfLines={1} adjustsFontSizeToFit style={{ maxWidth: inner * 1.9 }}>{center}</Text>
        </View>
      ) : null}
    </View>
  )
}

const styles = StyleSheet.create({
  center: { alignItems: "center", justifyContent: "center" },
})
