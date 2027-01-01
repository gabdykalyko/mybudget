import { queryClient } from "./client"
import { createOfflineCache } from "./offlineCache"
import { offlineStore } from "./offlineStore"

export const offline = createOfflineCache(offlineStore, queryClient)
