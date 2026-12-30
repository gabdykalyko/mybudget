/// <reference types="jest" />
import { privacyUrl } from "../lib/config"

// No EXPO_PUBLIC_API_URL in tests: the API in development on this machine.
describe("privacyUrl", () => {
  it("opens the policy in the app's language on the public site", () => {
    expect(privacyUrl("ru")).toBe("http://localhost:3000/privacy")
    expect(privacyUrl("kk")).toBe("http://localhost:3000/kk/privacy")
    expect(privacyUrl("en-US")).toBe("http://localhost:3000/en/privacy")
  })

  it("falls back to the binding Russian text", () => {
    expect(privacyUrl(undefined)).toBe("http://localhost:3000/privacy")
    expect(privacyUrl("de")).toBe("http://localhost:3000/privacy")
  })
})

it("tells the system which languages the app speaks, and asks for no Face ID", () => {
  const { expo } = require("../app.json")
  const options = (name: string) => expo.plugins.find((p: unknown) => Array.isArray(p) && p[0] === name)?.[1]
  expect(options("expo-localization").supportedLocales).toEqual(["ru", "kk", "en"])
  expect(options("expo-secure-store").faceIDPermission).toBe(false)
})
