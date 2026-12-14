import { useMemo } from "react"
import { useColorScheme } from "react-native"

import { palette, type Palette } from "./tokens"

export type { Palette }
export { radius, space, swatches, typeScale } from "./tokens"

// The theme follows the phone or the browser (STANDARDS §6): the same tokens
// in light and dark, from design/tokens.json.
export function usePalette(): Palette {
  return useColorScheme() === "dark" ? palette.dark : palette.light
}

export function useIsDark() {
  return useColorScheme() === "dark"
}

// A screen's StyleSheet, built once per theme: `const styles = useStyles(makeStyles)`.
export function useStyles<T>(make: (colors: Palette) => T): T {
  const colors = usePalette()
  return useMemo(() => make(colors), [make, colors])
}

/** A data colour (a category's, an account's) at low strength, for the
 *  circle behind its icon: the hex with an alpha byte. */
export function tint(hex: string, alpha = 0.14): string {
  const a = Math.round(alpha * 255).toString(16).padStart(2, "0")
  return /^#[0-9a-f]{6}$/i.test(hex) ? `${hex}${a}` : hex
}
