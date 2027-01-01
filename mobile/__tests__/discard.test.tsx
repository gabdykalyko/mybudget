import { render, screen, fireEvent } from "@testing-library/react-native"
import { Alert, Text } from "react-native"

import { Sheet } from "../components/Sheet"
import { hasInput, emptyDraft } from "../components/TransactionFields"

jest.mock("../lib/client", () => ({}))
jest.mock("react-i18next", () => ({ useTranslation: () => ({ t: (key: string) => key }) }))
jest.mock("react-native-safe-area-context", () => ({ useSafeAreaInsets: () => ({ top: 0, bottom: 0, left: 0, right: 0 }) }))

async function closeSheet(dirty: boolean, answer?: "discard.yes" | "discard.no") {
  const onClose = jest.fn()
  const alert = jest.spyOn(Alert, "alert").mockImplementation((_title, _message, buttons) => {
    buttons!.find((b) => b.text === answer)!.onPress!()
  })
  await render(<Sheet visible onClose={onClose} title="x" dirty={dirty}><Text>y</Text></Sheet>)
  // The cross; the backdrop carries the same label and goes the same way.
  for (const button of screen.getAllByRole("button", { name: "common.close" }).slice(-1)) await fireEvent.press(button)
  const asked = alert.mock.calls.length
  alert.mockRestore()
  return { asked, closed: onClose.mock.calls.length }
}

it("closes an untouched form at once", async () => {
  expect(await closeSheet(false)).toEqual({ asked: 0, closed: 1 })
})

it("asks before dropping what was typed", async () => {
  expect(await closeSheet(true, "discard.no")).toEqual({ asked: 1, closed: 0 })
  expect(await closeSheet(true, "discard.yes")).toEqual({ asked: 1, closed: 1 })
})

it("counts what a person put into a new operation, not what came chosen", () => {
  expect(hasInput(emptyDraft())).toBe(false)
  expect(hasInput({ ...emptyDraft("income"), accountId: 3 })).toBe(false)
  expect(hasInput({ ...emptyDraft(), amount: "1" })).toBe(true)
  expect(hasInput({ ...emptyDraft(), categoryId: 1 })).toBe(true)
  expect(hasInput({ ...emptyDraft(), description: "x" })).toBe(true)
})
