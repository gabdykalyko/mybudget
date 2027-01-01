import { usePreventRemove } from "expo-router/react-navigation"

import { useDiscardConfirm } from "./discard"

/** While `blocked`, leaving the screen (a swipe down, the cross, the system's
 *  back) asks first. */
export function useConfirmLeave(blocked: boolean) {
  const mayDiscard = useDiscardConfirm(true)
  usePreventRemove(blocked, async ({ repeat }) => {
    // `repeat` lifts the guard and does what was asked. Dispatching the same
    // action by hand meets the guard again, and asks again for ever.
    if (await mayDiscard()) repeat()
  })
}
