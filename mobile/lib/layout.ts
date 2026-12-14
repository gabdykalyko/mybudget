import { useWindowDimensions } from "react-native"

/** A tablet or a desktop browser: tabs move to a side rail, forms open as
 *  dialogs, cards sit side by side. */
export const WIDE = 768

export function useWide(): boolean {
  return useWindowDimensions().width >= WIDE
}
