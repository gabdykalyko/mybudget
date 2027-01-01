import { File, Paths } from "expo-file-system"

import type { Store } from "./offlineCache"

// In the cache directory: the system may drop it, and no backup takes it.
const file = () => new File(Paths.cache, "offline.json")

export const offlineStore: Store = {
  async read() {
    const saved = file()
    return saved.exists ? saved.text() : null
  },
  write(content) {
    const saved = file()
    if (!saved.exists) saved.create()
    saved.writeSync(content)
  },
  remove() {
    const saved = file()
    if (saved.exists) saved.delete()
  },
}
