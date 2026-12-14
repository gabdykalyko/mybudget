import { useState } from "react"
import { StyleSheet, View, type LayoutChangeEvent } from "react-native"
import Svg, { G, Line, Rect, Text as SvgText } from "react-native-svg"

import { formatCompact } from "../../lib/format"
import { space, typeScale, usePalette } from "../../lib/theme"
import { Text } from "../Text"

export interface BarGroup {
  key: string
  label: string
  values: number[]
}

/** Two (or more) bars side by side per period, on a shared scale with a few
 *  gridlines: web/'s monthly income-and-expense chart. Takes the width it is
 *  given. */
export function Bars({
  groups, series, height = 220, label,
}: {
  groups: BarGroup[]
  series: { name: string; color: string }[]
  height?: number
  label: string
}) {
  const colors = usePalette()
  const [width, setWidth] = useState(0)
  const onLayout = (e: LayoutChangeEvent) => setWidth(Math.round(e.nativeEvent.layout.width))

  const axis = 40
  const bottom = 22
  const top = 8
  const max = Math.max(1, ...groups.flatMap((g) => g.values))
  const step = niceStep(max / 4)
  const ceiling = Math.ceil(max / step) * step
  const ticks = Array.from({ length: Math.round(ceiling / step) + 1 }, (_, i) => i * step)
  const plotH = height - top - bottom
  const plotW = Math.max(0, width - axis)
  const slot = groups.length ? plotW / groups.length : 0
  const barW = Math.max(4, Math.min(22, (slot * 0.7) / Math.max(1, series.length)))
  const y = (v: number) => top + plotH - (v / ceiling) * plotH

  return (
    <View style={styles.wrap}>
      <View onLayout={onLayout} accessibilityRole="image" accessibilityLabel={label}>
        {width > 0 ? (
          <Svg width={width} height={height}>
            {ticks.map((tick) => (
              <G key={tick}>
                <Line x1={axis} x2={width} y1={y(tick)} y2={y(tick)} stroke={colors.line} strokeWidth={1} />
                <SvgText x={axis - 6} y={y(tick) + 4} fontSize={typeScale.caption} fill={colors.muted} textAnchor="end">
                  {formatCompact(tick)}
                </SvgText>
              </G>
            ))}
            {groups.map((group, gi) => {
              const x0 = axis + gi * slot + (slot - barW * series.length - 2 * (series.length - 1)) / 2
              return (
                <G key={group.key}>
                  {group.values.map((value, si) => (
                    <Rect
                      key={si}
                      x={x0 + si * (barW + 2)}
                      y={y(Math.max(0, value))}
                      width={barW}
                      height={Math.max(0, y(0) - y(Math.max(0, value)))}
                      rx={3}
                      fill={series[si].color}
                    />
                  ))}
                  <SvgText x={axis + gi * slot + slot / 2} y={height - 6} fontSize={typeScale.caption} fill={colors.muted} textAnchor="middle">
                    {group.label}
                  </SvgText>
                </G>
              )
            })}
          </Svg>
        ) : <View style={{ height }} />}
      </View>
      <View style={styles.legend}>
        {series.map((s) => (
          <View key={s.name} style={styles.legendItem}>
            <View style={[styles.dot, { backgroundColor: s.color }]} />
            <Text variant="small" tone="muted">{s.name}</Text>
          </View>
        ))}
      </View>
    </View>
  )
}

/** 1, 2 or 5 times a power of ten: gridlines at round amounts. */
function niceStep(raw: number): number {
  if (raw <= 0) return 1
  const power = 10 ** Math.floor(Math.log10(raw))
  const unit = raw / power
  return (unit <= 1 ? 1 : unit <= 2 ? 2 : unit <= 5 ? 5 : 10) * power
}

const styles = StyleSheet.create({
  wrap: { gap: space[2] },
  legend: { flexDirection: "row", justifyContent: "center", gap: space[4] },
  legendItem: { flexDirection: "row", alignItems: "center", gap: space[1] },
  dot: { width: 10, height: 10, borderRadius: 5 },
})
