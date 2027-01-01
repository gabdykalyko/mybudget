import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from "react"
import { StyleSheet, View } from "react-native"
import { useSafeAreaInsets } from "react-native-safe-area-context"

import { outcome } from "../lib/haptics"
import { radius, space, usePalette } from "../lib/theme"
import { Text } from "./Text"

type Tone = "success" | "error"
const ToastContext = createContext<(message: string, tone?: Tone) => void>(() => {})

/** A short message at the bottom ("Перевод выполнен"), gone in a few seconds. */
export function ToastProvider({ children }: { children: ReactNode }) {
  const colors = usePalette()
  const insets = useSafeAreaInsets()
  const [toast, setToast] = useState<{ message: string; tone: Tone } | null>(null)
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null)

  const show = useCallback((message: string, tone: Tone = "success") => {
    if (timer.current) clearTimeout(timer.current)
    setToast({ message, tone })
    outcome(tone === "success")
    timer.current = setTimeout(() => setToast(null), 3000)
  }, [])
  useEffect(() => () => { if (timer.current) clearTimeout(timer.current) }, [])

  return (
    <ToastContext.Provider value={show}>
      {children}
      {toast ? (
        <View pointerEvents="none" style={[styles.wrap, { bottom: insets.bottom + 88 }]}>
          <View
            accessibilityLiveRegion="polite"
            accessibilityRole="alert"
            style={[styles.toast, { backgroundColor: toast.tone === "error" ? colors.expense : colors.primary }]}
          >
            <Text weight="500" style={{ color: toast.tone === "error" ? colors.surface : colors.primaryInk }}>
              {toast.message}
            </Text>
          </View>
        </View>
      ) : null}
    </ToastContext.Provider>
  )
}

export function useToast() {
  return useContext(ToastContext)
}

const styles = StyleSheet.create({
  wrap: { position: "absolute", left: 0, right: 0, alignItems: "center", paddingHorizontal: space[4] },
  toast: { borderRadius: radius.md, paddingHorizontal: space[4], paddingVertical: space[3], maxWidth: 480 },
})
