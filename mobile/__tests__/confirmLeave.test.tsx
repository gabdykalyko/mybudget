import { router, Stack } from "expo-router"
import { act, renderRouter } from "expo-router/testing-library"
import { useEffect, useState } from "react"
import { Alert, Text } from "react-native"

import { useConfirmLeave } from "../lib/confirmLeave"

jest.mock("react-i18next", () => ({ useTranslation: () => ({ t: (key: string) => key }) }))

// The real router, with a screen that holds typed input and one that saves.
let save: () => void

function Form() {
  const [saved, setSaved] = useState(false)
  save = () => setSaved(true)
  useConfirmLeave(!saved)
  useEffect(() => { if (saved) router.back() }, [saved])
  return <Text>form</Text>
}

const routes = { _layout: () => <Stack />, index: () => <Text>list</Text>, form: Form }

function answer(choice: "discard.yes" | "discard.no") {
  return jest.spyOn(Alert, "alert").mockImplementation((_title, _message, buttons) => {
    buttons!.find((button) => button.text === choice)!.onPress!()
  })
}

async function openForm() {
  const app = await renderRouter(routes, { initialUrl: "/" })
  await act(() => router.push("/form"))
  expect(app.getPathname()).toBe("/form")
  return app
}

afterEach(() => jest.restoreAllMocks())

it("closes after one \"discard\"", async () => {
  const alert = answer("discard.yes")
  const app = await openForm()
  await act(() => router.back())
  expect(app.getPathname()).toBe("/")
  expect(alert).toHaveBeenCalledTimes(1)
})

it("stays on \"keep editing\", and asks again the next time", async () => {
  const alert = answer("discard.no")
  const app = await openForm()
  await act(() => router.back())
  await act(() => router.back())
  expect(app.getPathname()).toBe("/form")
  expect(alert).toHaveBeenCalledTimes(2)
})

it("does not ask after a successful save", async () => {
  const alert = answer("discard.no")
  const app = await openForm()
  await act(() => save())
  expect(app.getPathname()).toBe("/")
  expect(alert).not.toHaveBeenCalled()
})
