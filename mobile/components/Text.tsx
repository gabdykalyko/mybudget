import { Text as RNText, type TextProps, type TextStyle } from "react-native"

import { typeScale, usePalette } from "../lib/theme"

type Variant = "display" | "h1" | "h2" | "body" | "small" | "caption"
type Tone = "text" | "muted" | "income" | "expense" | "savings" | "accent" | "warning"

const WEIGHT: Record<Variant, TextStyle["fontWeight"]> = {
  display: "700", h1: "700", h2: "600", body: "400", small: "400", caption: "500",
}

/** Text in the type scale and the theme's colours. Numbers line up
 *  (tabular figures) so amounts in a column read at a glance. */
export function Text({
  variant = "body", tone = "text", weight, style, ...props
}: TextProps & { variant?: Variant; tone?: Tone; weight?: TextStyle["fontWeight"] }) {
  const colors = usePalette()
  const size = typeScale[variant]
  return (
    <RNText
      {...props}
      style={[
        {
          color: colors[tone],
          fontSize: size,
          lineHeight: Math.round(size * 1.35),
          fontWeight: weight ?? WEIGHT[variant],
          fontVariant: ["tabular-nums"],
        },
        style,
      ]}
    />
  )
}
