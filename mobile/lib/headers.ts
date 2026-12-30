import { Platform } from "react-native"

import type { Palette } from "./theme"

/** The header of every screen with a title, in the page's colours: large on
 *  iOS, collapsing as the page scrolls. */
export function headerOptions(colors: Palette) {
  return {
    headerShown: true,
    headerLargeTitleEnabled: Platform.OS === "ios",
    headerLargeTitleShadowVisible: false,
    headerLargeStyle: { backgroundColor: colors.bg },
    headerStyle: { backgroundColor: colors.bg },
    headerShadowVisible: false,
    headerTintColor: colors.text,
    headerTitleStyle: { fontSize: 20, fontWeight: "700" as const },
  }
}
