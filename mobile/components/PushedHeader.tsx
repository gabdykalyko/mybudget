import { router, Stack, useNavigation } from "expo-router"
import { useTranslation } from "react-i18next"

import { IconButton } from "./Button"

/** The header of a screen pushed from settings (categories, budgets, goals,
 *  recurring operations): back, and "add" on the right. Opened by a link
 *  with nothing to go back to, back goes to settings. */
export function PushedHeader({ addLabel, onAdd, canAdd = true }: { addLabel: string; onAdd: () => void; canAdd?: boolean }) {
  const { t } = useTranslation()
  const navigation = useNavigation()
  return (
    <Stack.Screen
      options={{
        ...(navigation.canGoBack()
          ? {}
          : { headerLeft: () => <IconButton icon="arrow-left" label={t("common.back")} onPress={() => router.replace("/settings")} /> }),
        headerRight: () => (
          <IconButton icon="plus" tone="accent" label={addLabel} onPress={onAdd} disabled={!canAdd} />
        ),
      }}
    />
  )
}
