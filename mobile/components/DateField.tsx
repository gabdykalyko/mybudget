import Feather from "@expo/vector-icons/Feather"
import DateTimePicker, { type DateTimePickerEvent } from "@react-native-community/datetimepicker"
import { useState } from "react"
import { Platform, Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { formatDay, parseDay, toDay } from "../lib/format"
import { radius, space, useIsDark, usePalette } from "../lib/theme"
import { Button } from "./Button"
import { Sheet } from "./Sheet"
import { Text } from "./Text"

/** A day ("2026-12-15"): the phone's own picker, a dialog on Android and a
 *  calendar in a sheet on iOS. The web build uses the browser's input
 *  (DateField.web.tsx). */
export function DateField({
  label, value, onChange, max,
}: { label: string; value: string; onChange: (day: string) => void; max?: string }) {
  const { t, i18n } = useTranslation()
  const colors = usePalette()
  const dark = useIsDark()
  const [open, setOpen] = useState(false)
  const [draft, setDraft] = useState(value)
  const locale = i18n.resolvedLanguage === "kk" ? "kk-KZ" : i18n.resolvedLanguage === "en" ? "en-GB" : "ru-RU"

  const onPicked = (event: DateTimePickerEvent, picked?: Date) => {
    if (Platform.OS === "android") {
      setOpen(false)
      if (event.type === "set" && picked) onChange(toDay(picked))
    } else if (picked) {
      setDraft(toDay(picked))
    }
  }

  return (
    <View style={styles.wrap}>
      <Text variant="small" tone="muted" weight="500">{label}</Text>
      <Pressable
        accessibilityRole="button"
        accessibilityLabel={label}
        accessibilityValue={{ text: formatDay(value, { year: true }) }}
        onPress={() => { setDraft(value); setOpen(true) }}
        style={[styles.field, { backgroundColor: colors.surface, borderColor: colors.line }]}
      >
        <Feather name="calendar" size={18} color={colors.muted} />
        <Text style={styles.grow}>{formatDay(value, { year: true })}</Text>
      </Pressable>
      {open && Platform.OS === "android" ? (
        <DateTimePicker value={parseDay(value)} mode="date" onChange={onPicked} maximumDate={max ? parseDay(max) : undefined} />
      ) : null}
      {Platform.OS === "ios" ? (
        <Sheet
          visible={open}
          onClose={() => setOpen(false)}
          title={label}
          footer={<Button title={t("common.save")} onPress={() => { onChange(draft); setOpen(false) }} />}
        >
          <DateTimePicker
            value={parseDay(draft)}
            mode="date"
            display="inline"
            locale={locale}
            themeVariant={dark ? "dark" : "light"}
            accentColor={colors.accent}
            maximumDate={max ? parseDay(max) : undefined}
            onChange={onPicked}
          />
        </Sheet>
      ) : null}
    </View>
  )
}

const styles = StyleSheet.create({
  wrap: { gap: space[1] },
  field: {
    minHeight: 44, borderWidth: 1, borderRadius: radius.md, paddingHorizontal: space[3],
    flexDirection: "row", alignItems: "center", gap: space[2],
  },
  grow: { flex: 1 },
})
