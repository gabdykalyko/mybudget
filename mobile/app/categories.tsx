import { router, Stack, useNavigation } from "expo-router"
import { useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button, IconButton } from "../components/Button"
import { Card } from "../components/Card"
import { ColorPicker } from "../components/ColorPicker"
import { DataIcon } from "../components/DataIcon"
import { Field } from "../components/Field"
import { IconPicker } from "../components/IconPicker"
import { Screen } from "../components/Screen"
import { Segmented } from "../components/Segmented"
import { Select } from "../components/Select"
import { Sheet } from "../components/Sheet"
import { Empty, Failed, Loading } from "../components/States"
import { Text } from "../components/Text"
import { useToast } from "../components/Toast"
import { $api, errorMessage, invalidateMoney, queryClient, type Category, type Kind, type Subcategory } from "../lib/client"
import { confirm } from "../lib/confirm"
import { space, swatches, usePalette } from "../lib/theme"

/** What the sheet is doing: changing a category, or adding one (under a parent). */
type Editing = { category: Category | Subcategory; parent: Category | null } | { create: true; parentId: number | null }

// web/'s categories page: expense and income, each top-level category with
// its subcategories. A person's own categories can be changed; the ones every
// account starts with can only get subcategories or be deleted. A category
// with operations cannot be deleted (the API refuses).
export default function Categories() {
  const { t } = useTranslation()
  const colors = usePalette()
  const navigation = useNavigation()
  const [type, setType] = useState<Kind>("expense")
  const [editing, setEditing] = useState<Editing | null>(null)
  const { data, isLoading, isError, refetch, isRefetching } = $api.useQuery("get", "/categories", { params: { query: { type } } })
  const categories = data ?? []

  const row = (category: Category | Subcategory, parent: Category | null) => (
    <Pressable
      key={category.id}
      accessibilityRole="button"
      accessibilityLabel={category.name}
      onPress={() => setEditing({ category, parent })}
      style={({ pressed }) => [styles.row, parent && styles.nested, pressed && { backgroundColor: colors.surface2 }]}
    >
      <DataIcon name={category.icon} color={category.color} size={parent ? 32 : 40} />
      <View style={styles.grow}>
        <Text weight={parent ? "400" : "500"} numberOfLines={1}>{category.name}</Text>
        {!parent && "subcategories" in category && category.subcategories?.length ? (
          <Text variant="small" tone="muted">{t("categories.subcategoriesCount", { count: category.subcategories.length })}</Text>
        ) : null}
      </View>
    </Pressable>
  )

  return (
    <Screen refreshing={isRefetching} onRefresh={refetch}>
      <Stack.Screen
        options={{
          // Opened by a link, with nothing to go back to: back to settings.
          ...(navigation.canGoBack()
            ? {}
            : { headerLeft: () => <IconButton icon="arrow-left" label={t("common.back")} onPress={() => router.replace("/settings")} /> }),
          headerRight: () => (
            <IconButton icon="plus" tone="accent" label={t("categories.newCategory")} onPress={() => setEditing({ create: true, parentId: null })} />
          ),
        }}
      />
      <Segmented
        stretch
        value={type}
        onChange={setType}
        options={[
          { value: "expense", label: t("categories.expense") },
          { value: "income", label: t("categories.income") },
        ]}
      />
      <Card padded={false}>
        {isLoading ? <Loading /> : isError ? <Failed onRetry={refetch} /> : categories.length === 0 ? (
          <Empty icon="tag" title={t("categories.noCategories")} />
        ) : (
          <View style={styles.list}>
            {categories.map((parent) => (
              <View key={parent.id}>
                {row(parent, null)}
                {(parent.subcategories ?? []).map((sub) => row(sub, parent))}
              </View>
            ))}
          </View>
        )}
      </Card>
      {editing ? (
        <CategorySheet
          // A new form for each thing edited: "add a subcategory" from a
          // category's sheet must not keep that sheet's fields.
          key={"create" in editing ? `new-${editing.parentId ?? 0}` : `edit-${editing.category.id}`}
          editing={editing}
          type={type}
          parents={categories}
          onClose={() => setEditing(null)}
          onAddSubcategory={(parentId) => setEditing({ create: true, parentId })}
        />
      ) : null}
    </Screen>
  )
}

function CategorySheet({
  editing, type, parents, onClose, onAddSubcategory,
}: {
  editing: Editing
  type: Kind
  parents: Category[]
  onClose: () => void
  onAddSubcategory: (parentId: number) => void
}) {
  const { t } = useTranslation()
  const colors = usePalette()
  const toast = useToast()
  const existing = "category" in editing ? editing.category : null
  const parentOfNew = "create" in editing ? parents.find((p) => p.id === editing.parentId) ?? null : null
  const [name, setName] = useState(existing?.name ?? "")
  const [color, setColor] = useState<string>(existing?.color ?? parentOfNew?.color ?? swatches[8])
  const [icon, setIcon] = useState(existing?.icon ?? parentOfNew?.icon ?? "circle")
  const [parentId, setParentId] = useState<number>("create" in editing ? editing.parentId ?? 0 : 0)
  const create = $api.useMutation("post", "/categories")
  const update = $api.useMutation("patch", "/categories/{id}")
  const remove = $api.useMutation("delete", "/categories/{id}")

  const locked = !!existing?.is_default
  const topLevel = existing && !existing.parent_id
  const refresh = () => {
    queryClient.invalidateQueries({ predicate: (q) => q.queryKey[1] === "/categories" })
    // Names and colours show in operations and reports too.
    invalidateMoney()
  }
  const failed = (error: unknown) => toast(errorMessage(error) ?? t("errors.generic"), "error")

  function save() {
    if (!name.trim()) {
      toast(t("errors.required"), "error")
      return
    }
    if (existing) {
      update.mutate(
        { params: { path: { id: existing.id } }, body: { category: { name: name.trim(), color, icon } } },
        { onSuccess: () => { refresh(); toast(t("categories.saved")); onClose() }, onError: failed },
      )
    } else {
      create.mutate(
        { body: { category: { name: name.trim(), category_type: type, color, icon, parent_id: parentId || null } } },
        { onSuccess: () => { refresh(); toast(t("categories.created")); onClose() }, onError: failed },
      )
    }
  }

  async function destroy() {
    if (!existing) return
    const yes = await confirm(t("common.delete"), t("categories.deleteConfirm"), t("common.delete"), t("common.cancel"))
    if (!yes) return
    remove.mutate(
      { params: { path: { id: existing.id } } },
      {
        onSuccess: () => { refresh(); toast(t("categories.deleted")); onClose() },
        // The API's one refusal here: the category still has operations.
        onError: () => toast(t("categories.hasTransactions"), "error"),
      },
    )
  }

  const title = existing
    ? locked ? existing.name : t("categories.editCategory")
    : parentOfNew ? t("categories.addSubcategory") : t("categories.newCategory")

  return (
    <Sheet
      visible
      onClose={onClose}
      title={title}
      footer={
        <>
          {locked ? null : (
            <Button title={t("common.save")} onPress={save} loading={create.isPending || update.isPending} disabled={!name.trim()} />
          )}
          {topLevel ? (
            <Button variant="outline" icon="plus" title={t("categories.addSubcategory")} onPress={() => onAddSubcategory(existing!.id)} />
          ) : null}
          {existing ? (
            <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} />
          ) : null}
        </>
      }
    >
      {locked ? (
        <View style={styles.lockedRow}>
          <DataIcon name={existing!.icon} color={existing!.color} />
          <Text tone="muted" variant="small" style={styles.grow}>{t("categories.defaultHint")}</Text>
        </View>
      ) : (
        <>
          <Field label={t("categories.name")} value={name} onChangeText={setName} maxLength={50} autoFocus={!existing} />
          {existing ? null : (
            <Select
              label={t("categories.parentCategory")}
              value={parentId}
              onChange={setParentId}
              options={[
                { value: 0, label: t("categories.noParent") },
                ...parents.map((p) => ({ value: p.id, label: p.name, icon: <DataIcon name={p.icon} color={p.color} size={28} /> })),
              ]}
            />
          )}
          <ColorPicker label={t("categories.color")} value={color} onChange={setColor} />
          <IconPicker label={t("categories.icon")} value={icon} color={color} onChange={setIcon} />
          <View style={[styles.preview, { borderColor: colors.line }]}>
            <DataIcon name={icon} color={color} />
            <Text weight="500">{name.trim() || t("categories.name")}</Text>
          </View>
        </>
      )}
    </Sheet>
  )
}

const styles = StyleSheet.create({
  list: { paddingVertical: space[2] },
  row: { flexDirection: "row", alignItems: "center", gap: space[3], paddingVertical: space[2], paddingHorizontal: space[4], minHeight: 52 },
  nested: { paddingLeft: space[8] + space[4] },
  grow: { flex: 1, minWidth: 0 },
  lockedRow: { flexDirection: "row", alignItems: "center", gap: space[3] },
  preview: { flexDirection: "row", alignItems: "center", gap: space[3], borderWidth: 1, borderRadius: 10, padding: space[3] },
})
