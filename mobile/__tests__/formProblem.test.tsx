import { act, renderHook } from "@testing-library/react-native"

import { useFormProblem } from "../components/FormProblem"
import { failureText } from "../lib/failure"

jest.mock("../lib/client", () => ({ errorMessage: (e: { error?: string }) => e?.error }))
jest.mock("react-i18next", () => ({ useTranslation: () => ({ t: (key: string) => key }) }))

it("says there is no connection when the request never arrived", () => {
  expect(failureText(new TypeError("Network request failed"), "offline", "generic")).toBe("offline")
  // What Expo's fetch, the one the app runs with, throws.
  expect(failureText(new Error("fetch failed: Could not connect to the server."), "offline", "generic")).toBe("offline")
  expect(failureText(new Error("boom"), "offline", "generic")).toBe("generic")
  expect(failureText({ error: "Слишком много" }, "offline", "generic")).toBe("Слишком много")
  expect(failureText({}, "offline", "generic")).toBe("generic")
})

it("keeps the reason on the form until the next try", async () => {
  const { result } = await renderHook(() => useFormProblem())
  // A mutation hands its onError more than the error.
  await act(() => (result.current.failed as (...args: unknown[]) => void)(new TypeError("x"), { body: {} }))
  expect(result.current.problem).toBe("errors.offline")
  await act(() => result.current.clear())
  expect(result.current.problem).toBeNull()
})
