import { Platform } from "react-native"

import type { Palette } from "./theme"

/** The header of every screen with a title: large on iOS, collapsing as the
 *  page scrolls.
 *
 *  iOS draws the bar itself. No background colour there: with a large title on
 *  iOS 26 a colour is painted over the title and it cannot be seen (expo-router
 *  says so where it builds the header, useHeaderConfigProps). Android keeps the
 *  page's colour. */
export function headerOptions(colors: Palette) {
  const shared = {
    headerShown: true,
    headerShadowVisible: false,
    headerTintColor: colors.text,
    headerTitleStyle: { fontSize: 20, fontWeight: "700" as const },
  }
  if (Platform.OS !== "ios") return { ...shared, headerStyle: { backgroundColor: colors.bg } }
  return {
    ...shared,
    headerLargeTitleEnabled: true,
    headerLargeTitleShadowVisible: false,
    // Before iOS 26 a clear bar needs its blur, or rows show through the title.
    ...(parseInt(String(Platform.Version), 10) < 26 ? { headerBlurEffect: "systemChromeMaterial" as const } : {}),
  }
}
