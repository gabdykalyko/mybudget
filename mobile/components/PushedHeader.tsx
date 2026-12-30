import { Stack } from "expo-router"

import { IconButton } from "./Button"

/** The header of a screen pushed from settings (categories, budgets, goals,
 *  recurring operations): "add" on the right. Back is the system's: the tabs
 *  are always underneath (app/_layout.tsx). */
export function PushedHeader({ addLabel, onAdd, canAdd = true }: { addLabel: string; onAdd: () => void; canAdd?: boolean }) {
  return (
    <Stack.Screen
      options={{
        headerRight: () => (
          <IconButton icon="plus" tone="accent" label={addLabel} onPress={onAdd} disabled={!canAdd} />
        ),
      }}
    />
  )
}
