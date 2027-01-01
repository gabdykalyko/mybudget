import Feather from "@expo/vector-icons/Feather"
import { router } from "expo-router"
import { useState } from "react"
import { Keyboard, Linking, Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import app from "../../../app.json"
import { Button } from "../../../components/Button"
import { Card } from "../../../components/Card"
import { Field } from "../../../components/Field"
import { Screen } from "../../../components/Screen"
import { Segmented } from "../../../components/Segmented"
import { Select } from "../../../components/Select"
import { Text } from "../../../components/Text"
import { useToast } from "../../../components/Toast"
import { useAuth } from "../../../lib/auth"
import { $api } from "../../../lib/client"
import { privacyUrl } from "../../../lib/config"
import { confirm } from "../../../lib/confirm"
import { failureText } from "../../../lib/failure"
import { changeLanguage } from "../../../lib/i18n"
import { LANGUAGES, type AppLanguage } from "../../../lib/language"
import { savedReminder, setReminder } from "../../../lib/reminder"
import { formatReminder, parseReminder, REMINDER_HOURS, type ReminderTime } from "../../../lib/reminderTime"
import { space, usePalette } from "../../../lib/theme"

// The screens behind settings: categories, and planning (as on the site).
const PLANS = [
  { path: "/categories", icon: "tag", label: "nav.categories" },
  { path: "/budgets", icon: "pie-chart", label: "nav.budgets" },
  { path: "/goals", icon: "target", label: "nav.goals" },
  { path: "/recurring", icon: "repeat", label: "nav.recurring" },
] as const

// Language, the daily reminder, the profile (the Telegram account is
// read-only, the name can change), the currency, the screens behind settings,
// signing out and deleting the account with everything in it.
export default function Settings() {
  const { t, i18n } = useTranslation()
  const colors = usePalette()
  const toast = useToast()
  const { user, setUser, logout, logoutEverywhere, deleteAccount } = useAuth()
  // What the person is typing; until they type, the name the API has.
  const [draft, setName] = useState<string | null>(null)
  const name = draft ?? user?.name ?? ""
  const [deleting, setDeleting] = useState(false)
  const rename = $api.useMutation("patch", "/user")

  const language = (i18n.resolvedLanguage ?? "ru") as AppLanguage
  const [reminder, setReminderTime] = useState<ReminderTime | null>(savedReminder)

  // The reminder's text is in the language it was set in, so a new language
  // sets it again.
  function reminderText(lng: string) {
    const tl = i18n.getFixedT(lng)
    return { title: tl("settings.reminderTitle"), body: tl("settings.reminderBody"), channel: tl("settings.reminderChannel") }
  }

  async function chooseReminder(value: string) {
    const time = parseReminder(value)
    try {
      if (await setReminder(time, reminderText(language)) === "denied") {
        setReminderTime(null)
        toast(t("settings.reminderDenied"), "error")
        return
      }
      setReminderTime(time)
      toast(time ? t("settings.reminderOn", { time: formatReminder(time) }) : t("settings.reminderOff"))
    } catch {
      toast(t("errors.generic"), "error")
    }
  }

  async function chooseLanguage(lng: AppLanguage) {
    await changeLanguage(lng)
    if (reminder) setReminder(reminder, reminderText(lng)).catch(() => {})
  }
  const nameChanged = name.trim().length > 0 && name.trim() !== user?.name

  function saveName() {
    // The message at the bottom would be under the keyboard.
    Keyboard.dismiss()
    rename.mutate(
      { body: { user: { name: name.trim() } } },
      {
        onSuccess: (updated) => { setUser(updated); setName(null); toast(t("settings.nameSaved")) },
        onError: (error) => toast(failureText(error, t("errors.offline"), t("errors.generic")), "error"),
      },
    )
  }

  async function signOut() {
    if (await confirm(t("settings.signOut"), t("settings.signOutConfirm"), t("settings.signOut"), t("common.cancel"))) {
      await logout()
    }
  }

  async function signOutEverywhere() {
    const yes = await confirm(t("settings.signOutEverywhere"), t("settings.signOutEverywhereConfirm"), t("settings.signOutEverywhere"), t("common.cancel"))
    if (!yes) return
    try {
      await logoutEverywhere()
    } catch (error) {
      toast(failureText(error, t("errors.offline"), t("errors.generic")), "error")
    }
  }

  async function removeAccount() {
    const yes = await confirm(t("settings.deleteTitle"), t("settings.deleteConfirm"), t("common.delete"), t("common.cancel"))
    if (!yes) return
    setDeleting(true)
    try {
      await deleteAccount()
    } catch (error) {
      setDeleting(false)
      toast(failureText(error, t("errors.offline"), t("errors.generic")), "error")
    }
  }

  return (
    <Screen>
      <Card title={t("settings.language")}>
        <Segmented
          stretch
          value={language}
          options={LANGUAGES.map((lng) => ({ value: lng, label: t(`settings.languages.${lng}`) }))}
          onChange={chooseLanguage}
        />
      </Card>

      <Card title={t("settings.reminder")}>
        <View style={styles.gap}>
          <Text variant="small" tone="muted">{t("settings.reminderHint")}</Text>
          <Select
            label={t("settings.reminderTime")}
            value={reminder ? formatReminder(reminder) : "off"}
            options={[
              { value: "off", label: t("settings.reminderOff") },
              ...REMINDER_HOURS.map((hour) => {
                const time = formatReminder({ hour, minute: 0 })
                return { value: time, label: time }
              }),
            ]}
            onChange={chooseReminder}
          />
        </View>
      </Card>

      <Card title={t("settings.profile")}>
        <View style={styles.gap}>
          <View style={styles.row}>
            <Feather name="send" size={18} color={colors.telegram} />
            <Text tone="muted" style={styles.grow}>{t("settings.telegram")}</Text>
            <Text weight="500">{user?.telegram_username ? `@${user.telegram_username}` : "—"}</Text>
          </View>
          <Field label={t("settings.name")} value={name} onChangeText={setName} maxLength={100} autoComplete="name" />
          <Button
            title={t("common.save")}
            onPress={saveName}
            disabled={!nameChanged}
            loading={rename.isPending}
            style={styles.start}
          />
        </View>
      </Card>

      <Card title={t("settings.preferences")}>
        <View style={styles.gap}>
          <View style={styles.row}>
            <Text tone="muted" style={styles.grow}>{t("settings.currency")}</Text>
            <Text weight="500">₸ KZT</Text>
          </View>
          {PLANS.map((link) => (
            <Pressable
              key={link.path}
              accessibilityRole="button"
              accessibilityLabel={t(link.label)}
              onPress={() => router.push(link.path)}
              style={({ pressed }) => [styles.row, styles.link, pressed && { opacity: 0.6 }]}
            >
              <Feather name={link.icon} size={18} color={colors.muted} />
              <Text style={styles.grow}>{t(link.label)}</Text>
              <Feather name="chevron-right" size={18} color={colors.muted} />
            </Pressable>
          ))}
        </View>
      </Card>

      <Card>
        <View style={styles.gap}>
          <Button variant="outline" icon="log-out" title={t("settings.signOut")} onPress={signOut} />
          <Button variant="outline" icon="lock" title={t("settings.signOutEverywhere")} onPress={signOutEverywhere} />
          <Text variant="small" tone="muted">{t("settings.signOutEverywhereHint")}</Text>
        </View>
      </Card>

      <Card title={t("settings.deleteTitle")} style={{ borderColor: colors.expense }}>
        <View style={styles.gap}>
          <Text variant="small" tone="muted">{t("settings.deleteDescription")}</Text>
          <Button variant="danger" icon="trash-2" title={t("settings.deleteButton")} onPress={removeAccount} loading={deleting} />
        </View>
      </Card>

      <View style={styles.footer}>
        <Text variant="small" tone="muted">{t("settings.appVersion", { version: app.expo.version })}</Text>
        <Pressable accessibilityRole="link" onPress={() => Linking.openURL(privacyUrl(i18n.language))} style={styles.link}>
          <Text variant="small" tone="muted" style={styles.underline}>{t("telegram.privacy")}</Text>
        </Pressable>
      </View>
    </Screen>
  )
}

const styles = StyleSheet.create({
  gap: { gap: space[3] },
  row: { flexDirection: "row", alignItems: "center", gap: space[2], minHeight: 32 },
  grow: { flex: 1 },
  start: { alignSelf: "flex-start" },
  footer: { alignItems: "center", gap: space[1] },
  link: { minHeight: 44, justifyContent: "center" },
  underline: { textDecorationLine: "underline" },
})
