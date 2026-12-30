import { useWindowDimensions } from "react-native"

/** A tablet (the app supports the iPad): tabs move to a side rail, forms
 *  open as dialogs, cards sit side by side. */
export const WIDE = 768

export function useWide(): boolean {
  return useWindowDimensions().width >= WIDE
}

/** From this text size up (the phone's accessibility sizes) things that sit
 *  side by side stack, so words and amounts wrap instead of being cut. The
 *  text itself is never capped. */
export const LARGE_TEXT = 1.35

export function useLargeText(): boolean {
  return useWindowDimensions().fontScale >= LARGE_TEXT
}
