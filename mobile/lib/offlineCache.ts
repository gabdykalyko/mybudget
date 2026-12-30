import { dehydrate, hydrate, type QueryClient } from "@tanstack/react-query"

import type { User } from "./client"

// What the screens last showed, kept on the phone so they are not empty with
// no connection. It is a person's money data: it belongs to one user id, and
// goes on sign-out, on an ended session and when another person signs in.

/** Where it is kept: one small file (lib/offlineStore.ts). */
export interface Store {
  read(): Promise<string | null>
  write(content: string): void
  remove(): void
}

interface Saved {
  version: 1
  savedAt: number
  user: User
  state: ReturnType<typeof dehydrate>
}

/** As long as a session lasts on the site; older than that is not shown. */
export const MAX_AGE_MS = 30 * 24 * 60 * 60 * 1000
const MAX_QUERIES = 60
const DELAY_MS = 1000

export function createOfflineCache(store: Store, client: QueryClient) {
  let owner: User | null = null
  let timer: ReturnType<typeof setTimeout> | null = null
  // Bumped by wipe: a read that began before it must not bring anything back.
  let generation = 0

  function cancel() {
    if (timer) clearTimeout(timer)
    timer = null
  }

  function saveNow() {
    cancel()
    if (!owner) return
    // Whatever was read once stays readable after a failed refresh too.
    const state = dehydrate(client, {
      shouldDehydrateMutation: () => false,
      shouldDehydrateQuery: (query) => query.state.data !== undefined,
    })
    const queries = state.queries
      .sort((a, b) => b.state.dataUpdatedAt - a.state.dataUpdatedAt)
      .slice(0, MAX_QUERIES)
      .map((query) => ({
        ...query,
        promise: undefined,
        state: { ...query.state, status: "success" as const, error: null, fetchStatus: "idle" as const, fetchFailureReason: null },
      }))
    const saved: Saved = { version: 1, savedAt: Date.now(), user: owner, state: { ...state, queries } }
    try {
      store.write(JSON.stringify(saved))
    } catch {
      // A full disk: the app works, only without the copy.
    }
  }

  client.getQueryCache().subscribe((event) => {
    if (!owner || event.type !== "updated" || timer) return
    timer = setTimeout(saveNow, DELAY_MS)
  })

  async function read(): Promise<Saved | null> {
    try {
      const content = await store.read()
      if (!content) return null
      const saved = JSON.parse(content) as Saved
      if (saved.version !== 1 || !saved.user?.id || Date.now() - saved.savedAt > MAX_AGE_MS) return null
      return saved
    } catch {
      return null
    }
  }

  function wipe() {
    generation += 1
    owner = null
    cancel()
    try {
      store.remove()
    } catch {
      // Nothing to remove.
    }
  }

  return {
    wipe,
    saveNow,
    /** Signed in as `user`: brings back their copy, drops anybody else's. */
    async adopt(user: User) {
      if (owner && owner.id !== user.id) {
        wipe()
        client.clear()
      }
      const mine = generation
      const saved = await read()
      if (mine !== generation) return
      if (saved && saved.user.id === user.id) hydrate(client, saved.state)
      else if (saved) store.remove()
      owner = user
    },
    /** With no connection: whose copy there is, with its data brought back. */
    async restore(): Promise<User | null> {
      const mine = generation
      const saved = await read()
      if (mine !== generation || !saved) return null
      hydrate(client, saved.state)
      owner = saved.user
      return saved.user
    },
  }
}
