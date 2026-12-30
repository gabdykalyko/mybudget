import { Platform } from "react-native"

import { headerOptions } from "../lib/headers"
import type { Palette } from "../lib/theme"

const colors = { bg: "#ffffff", text: "#000000" } as Palette

it("paints no background behind a large title on iOS, where it hides the title", () => {
  expect(Platform.OS).toBe("ios")
  const options = headerOptions(colors)
  expect(options).toMatchObject({ headerLargeTitleEnabled: true })
  expect(options).not.toHaveProperty("headerStyle")
  expect(options).not.toHaveProperty("headerLargeStyle")
})
