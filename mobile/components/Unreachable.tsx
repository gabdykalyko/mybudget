import Feather from "@expo/vector-icons/Feather"
import { Modal, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { useAuth } from "../lib/auth"
import { space, usePalette } from "../lib/theme"
import { Button } from "./Button"
import { Text } from "./Text"

// Signed in, but the API cannot be reached on launch. The session is kept
// (only a 401 ends it), so this offers a retry, not the sign-in screen.
export function Unreachable() {
  const colors = usePalette()
  const { t } = useTranslation()
  const { user, unreachable, refresh } = useAuth()
  return (
    <Modal visible={unreachable && !user} transparent animationType="fade">
      <View style={[styles.page, { backgroundColor: colors.bg }]}>
        <Feather name="wifi-off" size={32} color={colors.muted} />
        <Text style={styles.text}>{t("common.unreachable")}</Text>
        <Button icon="refresh-cw" title={t("common.retry")} onPress={() => refresh()} />
      </View>
    </Modal>
  )
}

const styles = StyleSheet.create({
  page: { flex: 1, justifyContent: "center", alignItems: "center", padding: space[6], gap: space[3] },
  text: { textAlign: "center", maxWidth: 360 },
})
