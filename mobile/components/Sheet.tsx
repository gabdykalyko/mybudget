import { KeyboardAvoidingView, Modal, Pressable, ScrollView, StyleSheet, View } from "react-native"
import { useSafeAreaInsets } from "react-native-safe-area-context"
import type { ReactNode } from "react"
import { useTranslation } from "react-i18next"

import { useDiscardConfirm } from "../lib/discard"
import { useWide } from "../lib/layout"
import { radius, space, usePalette } from "../lib/theme"
import { IconButton } from "./Button"
import { Text } from "./Text"

/** A form or a choice over the screen: a sheet from the bottom on a phone,
 *  a dialog in the middle on a wide screen. A tap outside closes it. */
export function Sheet({
  visible, onClose, title, children, footer, problem, dirty = false,
}: {
  visible: boolean
  onClose: () => void
  title: string
  children: ReactNode
  footer?: ReactNode
  /** Why the form was not sent (useFormProblem). */
  problem?: string | null
  /** Something is typed: ask before closing without saving. */
  dirty?: boolean
}) {
  const { t } = useTranslation()
  const colors = usePalette()
  const wide = useWide()
  const insets = useSafeAreaInsets()
  const mayDiscard = useDiscardConfirm(dirty)
  const dismiss = async () => { if (await mayDiscard()) onClose() }
  return (
    <Modal visible={visible} transparent animationType={wide ? "fade" : "slide"} onRequestClose={dismiss}>
      <KeyboardAvoidingView
        behavior="padding"
        style={[styles.backdrop, wide ? styles.center : styles.bottom]}
      >
        <Pressable
          style={[StyleSheet.absoluteFill, { backgroundColor: colors.overlay }]}
          onPress={dismiss}
          accessibilityRole="button"
          accessibilityLabel={t("common.close")}
        />
        <View
          accessibilityViewIsModal
          style={[
            styles.panel,
            { backgroundColor: colors.surface, paddingBottom: wide ? space[4] : space[4] + insets.bottom },
            wide ? styles.dialog : styles.sheet,
          ]}
        >
          <View style={styles.head}>
            <Text variant="h2" style={styles.title} accessibilityRole="header">{title}</Text>
            <IconButton icon="x" label={t("common.close")} onPress={dismiss} />
          </View>
          <ScrollView keyboardShouldPersistTaps="handled" keyboardDismissMode="on-drag" contentContainerStyle={styles.body}>
            {children}
          </ScrollView>
          {/* Outside the scroll: the buttons stay above the keyboard. */}
          {footer || problem ? (
            <View style={styles.footer}>
              {problem ? <Text variant="small" tone="expense" accessibilityRole="alert">{problem}</Text> : null}
              {footer}
            </View>
          ) : null}
        </View>
      </KeyboardAvoidingView>
    </Modal>
  )
}

const styles = StyleSheet.create({
  backdrop: { flex: 1 },
  bottom: { justifyContent: "flex-end" },
  center: { justifyContent: "center", alignItems: "center", padding: space[6] },
  // Shrinks into what the keyboard leaves, so its head and buttons stay on screen.
  panel: { maxHeight: "92%", flexShrink: 1 },
  sheet: { borderTopLeftRadius: radius.xl, borderTopRightRadius: radius.xl },
  dialog: { width: "100%", maxWidth: 480, borderRadius: radius.xl },
  head: {
    flexDirection: "row", alignItems: "center", justifyContent: "space-between",
    paddingLeft: space[4], paddingRight: space[2], paddingTop: space[2],
  },
  title: { flex: 1 },
  body: { padding: space[4], paddingTop: space[2], gap: space[4] },
  footer: { paddingHorizontal: space[4], gap: space[2] },
})
