import Feather from "@expo/vector-icons/Feather"
import { useState } from "react"
import { ActivityIndicator, Image, Linking, Pressable, ScrollView, StyleSheet, View } from "react-native"
import { useSafeAreaInsets } from "react-native-safe-area-context"
import { useTranslation } from "react-i18next"

import { Button } from "../../components/Button"
import { Text } from "../../components/Text"
import { useAuth, type TelegramOutcome } from "../../lib/auth"
import { privacyUrl } from "../../lib/config"
import { changeLanguage } from "../../lib/i18n"
import { LANGUAGES, type AppLanguage } from "../../lib/language"
import { radius, space, usePalette } from "../../lib/theme"

type Phase = "idle" | "waiting" | "done"

// The only way in (STANDARDS §2, docs/decisions.md): Telegram opens, the
// person presses in the bot the code this screen shows (number matching),
// and this screen, which has been asking all along, signs in. There is no
// password and no separate sign-up.
export default function Login() {
  const { t, i18n } = useTranslation()
  const colors = usePalette()
  const insets = useSafeAreaInsets()
  const { signInWithTelegram, cancelTelegram, reopenTelegram } = useAuth()
  const [phase, setPhase] = useState<Phase>("idle")
  const [outcome, setOutcome] = useState<TelegramOutcome | null>(null)
  const [code, setCode] = useState<string | null>(null)

  async function start() {
    setOutcome(null)
    setCode(null)
    setPhase("waiting")
    const result = await signInWithTelegram(setCode)
    if (result === "signedIn") {
      setPhase("done")
      return
    }
    setPhase("idle")
    if (result !== "cancelled") setOutcome(result)
  }

  const message =
    outcome === "rejected" ? t("telegram.rejected")
      : outcome === "expired" ? t("telegram.expired")
        : outcome === "unavailable" ? t("telegram.unavailable")
          : outcome === "failed" ? t("common.unreachable")
            : null

  return (
    <ScrollView
      style={{ backgroundColor: colors.bg }}
      contentContainerStyle={[styles.page, { paddingTop: insets.top + space[6], paddingBottom: insets.bottom + space[6] }]}
    >
      <View style={styles.languages} accessibilityRole="radiogroup" accessibilityLabel={t("settings.language")}>
        {LANGUAGES.map((lng: AppLanguage) => {
          const on = i18n.resolvedLanguage === lng
          return (
            <Pressable
              key={lng}
              accessibilityRole="radio"
              accessibilityState={{ checked: on }}
              accessibilityLabel={t(`settings.languages.${lng}`)}
              onPress={() => changeLanguage(lng)}
              style={[styles.language, on && { backgroundColor: colors.surface2 }]}
            >
              <Text variant="small" weight={on ? "600" : "400"} tone={on ? "text" : "muted"}>{lng.toUpperCase()}</Text>
            </Pressable>
          )
        })}
      </View>

      <View style={[styles.card, { backgroundColor: colors.surface, borderColor: colors.line }]}>
        <Image source={require("../../assets/images/logo.png")} style={styles.logo} accessibilityIgnoresInvertColors />
        <View style={styles.titles}>
          <Text variant="display" accessibilityRole="header">Budget</Text>
          <Text tone="muted" style={styles.center}>{t("telegram.tagline")}</Text>
        </View>

        {phase === "idle" ? (
          <View style={styles.block}>
            <Text style={styles.center}>{t("telegram.intro")}</Text>
            <Button variant="telegram" icon="send" title={t("telegram.loginButton")} onPress={start} />
            {message ? (
              <View style={[styles.notice, { backgroundColor: colors.expenseSoft }]} accessibilityRole="alert">
                <Feather name="alert-circle" size={16} color={colors.expense} />
                <Text variant="small" style={[styles.grow, { color: colors.expense }]}>{message}</Text>
              </View>
            ) : null}
            <Text variant="small" tone="muted" style={styles.center}>{t("telegram.footnote")}</Text>
          </View>
        ) : phase === "waiting" ? (
          <View style={styles.block} accessibilityLiveRegion="polite">
            {code ? (
              <View style={[styles.code, { backgroundColor: colors.surface2 }]} accessible accessibilityLabel={`${t("telegram.code")}: ${code.split("").join(" ")}`}>
                <Text variant="small" tone="muted">{t("telegram.code")}</Text>
                <Text variant="display" style={styles.codeDigits}>{code}</Text>
              </View>
            ) : null}
            <ActivityIndicator color={colors.telegram} />
            <Text weight="600" style={styles.center}>{t("telegram.waiting")}</Text>
            <Text variant="small" tone="muted" style={styles.center}>{t("telegram.waitingHint")}</Text>
            <Button variant="outline" icon="send" title={t("telegram.openAgain")} onPress={reopenTelegram} />
            <Button variant="ghost" title={t("telegram.cancel")} onPress={cancelTelegram} />
          </View>
        ) : (
          <View style={styles.block} accessibilityLiveRegion="polite">
            <ActivityIndicator color={colors.income} />
            <Text weight="600" style={styles.center}>{t("telegram.done")}</Text>
          </View>
        )}
      </View>

      <Pressable accessibilityRole="link" onPress={() => Linking.openURL(privacyUrl(i18n.language))} style={styles.link}>
        <Text variant="small" tone="muted" style={styles.underline}>{t("telegram.privacy")}</Text>
      </Pressable>
    </ScrollView>
  )
}

const styles = StyleSheet.create({
  page: { flexGrow: 1, alignItems: "center", justifyContent: "center", padding: space[4], gap: space[4] },
  languages: { flexDirection: "row", gap: space[1] },
  language: { minWidth: 44, minHeight: 36, borderRadius: radius.md, alignItems: "center", justifyContent: "center" },
  card: { width: "100%", maxWidth: 420, borderWidth: 1, borderRadius: radius.xl, padding: space[6], gap: space[6] },
  logo: { width: 64, height: 64, borderRadius: radius.lg, alignSelf: "center" },
  titles: { alignItems: "center", gap: space[1] },
  block: { gap: space[3] },
  center: { textAlign: "center" },
  code: { alignItems: "center", gap: space[1], padding: space[3], borderRadius: radius.md },
  codeDigits: { letterSpacing: 6, fontVariant: ["tabular-nums"] },
  notice: { flexDirection: "row", gap: space[2], padding: space[3], borderRadius: radius.md, alignItems: "center" },
  grow: { flex: 1 },
  link: { minHeight: 44, justifyContent: "center", paddingHorizontal: space[2] },
  underline: { textDecorationLine: "underline" },
})
