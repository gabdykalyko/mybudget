import { QueryClient } from "@tanstack/react-query"

import type { User } from "../lib/client"
import { createOfflineCache, MAX_AGE_MS, type Store } from "../lib/offlineCache"

const person = (id: number) => ({ id, name: `Выдуманный человек ${id}` }) as unknown as User
const KEY = ["get", "/accounts", {}]

function phone() {
  let content: string | null = null
  const store: Store = {
    async read() { return content },
    write(next) { content = next },
    remove() { content = null },
  }
  // One run of the app: its own memory, the same disk.
  const launch = () => {
    const client = new QueryClient({ defaultOptions: { queries: { gcTime: Infinity } } })
    return { client, cache: createOfflineCache(store, client) }
  }
  return { launch, saved: () => content }
}

async function usedBy(device: ReturnType<typeof phone>, user: User) {
  const app = device.launch()
  await app.cache.adopt(user)
  app.client.setQueryData(KEY, [{ id: 1, name: "Выдуманный счёт" }])
  app.cache.saveNow()
  return app
}

it("brings back what was shown when there is no connection", async () => {
  const device = phone()
  await usedBy(device, person(1))

  const next = device.launch()
  expect((await next.cache.restore())?.id).toBe(1)
  expect(next.client.getQueryData(KEY)).toEqual([{ id: 1, name: "Выдуманный счёт" }])
})

it("leaves nothing behind after sign-out", async () => {
  const device = phone()
  const app = await usedBy(device, person(1))
  app.cache.wipe()
  app.cache.saveNow()

  expect(device.saved()).toBeNull()
  expect(await device.launch().cache.restore()).toBeNull()
})

it("drops the other person's copy when somebody else signs in", async () => {
  const device = phone()
  await usedBy(device, person(1))

  const next = device.launch()
  await next.cache.adopt(person(2))
  expect(next.client.getQueryData(KEY)).toBeUndefined()
  expect(device.saved()).toBeNull()
})

it("clears memory too when the account changes without a sign-out", async () => {
  const device = phone()
  const app = await usedBy(device, person(1))
  await app.cache.adopt(person(2))
  expect(app.client.getQueryData(KEY)).toBeUndefined()
})

it("does not bring a copy back if sign-out happens while it is being read", async () => {
  const device = phone()
  await usedBy(device, person(1))

  const next = device.launch()
  const reading = next.cache.restore()
  next.cache.wipe()
  expect(await reading).toBeNull()
  expect(next.client.getQueryData(KEY)).toBeUndefined()
})

it("forgets a copy older than a month", async () => {
  const device = phone()
  await usedBy(device, person(1))
  jest.spyOn(Date, "now").mockReturnValue(Date.now() + MAX_AGE_MS + 1000)
  expect(await device.launch().cache.restore()).toBeNull()
  jest.restoreAllMocks()
})
