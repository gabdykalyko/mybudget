import { useNavigation } from "expo-router"
import { useLayoutEffect, useState } from "react"
import { Pressable, StyleSheet, View } from "react-native"
import { useTranslation } from "react-i18next"

import { Button, IconButton } from "../../../components/Button"
import { Card } from "../../../components/Card"
import { ColorPicker } from "../../../components/ColorPicker"
import { DataIcon, accountTypeIcon } from "../../../components/DataIcon"
import { Field, cleanAmount } from "../../../components/Field"
import { Screen } from "../../../components/Screen"
import { Sheet } from "../../../components/Sheet"
import { Empty, Failed, Loading } from "../../../components/States"
import { Text } from "../../../components/Text"
import { useToast } from "../../../components/Toast"
import { TransferSheet } from "../../../components/TransferSheet"
import { $api, invalidateMoney, type Account } from "../../../lib/client"
import { confirm } from "../../../lib/confirm"
import { formatMoney } from "../../../lib/format"
import { useLargeText } from "../../../lib/layout"
import { space, swatches, usePalette } from "../../../lib/theme"
import { useDirty } from "../../../lib/discard"
import { useFormProblem } from "../../../components/FormProblem"

type AccountType = Account["account_type"]
const TYPES: AccountType[] = ["cash", "card", "savings", "investment"]

// web/'s accounts page: the total across them, each with its balance, and
// adding, changing, deleting one, or moving money between two.
export default function Accounts() {
  const { t } = useTranslation()
  const colors = usePalette()
  const large = useLargeText()
  const navigation = useNavigation()
  const { data, isLoading, error, isError, refetch, isRefetching } = $api.useQuery("get", "/accounts")
  const [editing, setEditing] = useState<Account | "new" | null>(null)
  const [transfer, setTransfer] = useState(false)

  const accounts = data ?? []
  const total = accounts.reduce((sum, a) => sum + Number(a.balance), 0)

  useLayoutEffect(() => {
    navigation.setOptions({
      headerRight: () => (
        <View style={styles.headerRight}>
          <IconButton icon="plus" tone="accent" label={t("accounts.newAccount")} onPress={() => setEditing("new")} />
        </View>
      ),
    })
  }, [navigation, t])

  return (
    <Screen refreshing={isRefetching} onRefresh={refetch}>
      {isLoading ? <Loading /> : isError && !data ? <Failed onRetry={refetch} error={error} /> : (
        <>
          <Card style={{ backgroundColor: colors.primary, borderColor: colors.primary }}>
            <Text variant="small" style={{ color: colors.primaryInk, opacity: 0.75 }}>{t("accounts.totalBalance")}</Text>
            <Text variant="display" style={{ color: colors.primaryInk }} numberOfLines={1} adjustsFontSizeToFit>
              {formatMoney(total)}
            </Text>
            <View style={[styles.totalFoot, large && styles.totalFootStacked]}>
              <Text variant="small" style={{ color: colors.primaryInk, opacity: 0.75 }}>
                {t("accounts.accountsCount", { count: accounts.length })}
              </Text>
              {accounts.length > 1 ? (
                <Button small variant="outline" icon="repeat" title={t("accounts.transfer")} onPress={() => setTransfer(true)} />
              ) : null}
            </View>
          </Card>

          {accounts.length === 0 ? (
            <Card>
              <Empty
                icon="credit-card"
                title={t("accounts.noAccounts")}
                hint={t("accounts.addFirst")}
                action={<Button small icon="plus" title={t("common.add")} onPress={() => setEditing("new")} />}
              />
            </Card>
          ) : (
            <Card padded={false}>
              <View style={styles.list}>
                {accounts.map((account) => (
                  <Pressable
                    key={account.id}
                    accessibilityRole="button"
                    onPress={() => setEditing(account)}
                    style={({ pressed }) => [styles.row, pressed && { backgroundColor: colors.surface2 }]}
                  >
                    <DataIcon icon={accountTypeIcon(account.account_type)} color={account.color} />
                    <View style={[styles.body, large && styles.bodyStacked]}>
                      <View style={large ? undefined : styles.grow}>
                        <Text weight="500" numberOfLines={large ? undefined : 1}>{account.name}</Text>
                        <Text variant="small" tone="muted">{t(`accounts.types.${account.account_type}`)}</Text>
                      </View>
                      <Text weight="600" tone={Number(account.balance) < 0 ? "expense" : "text"}>
                        {formatMoney(Number(account.balance))}
                      </Text>
                    </View>
                  </Pressable>
                ))}
              </View>
            </Card>
          )}
        </>
      )}

      {editing ? <AccountSheet account={editing === "new" ? null : editing} onClose={() => setEditing(null)} /> : null}
      <TransferSheet visible={transfer} onClose={() => setTransfer(false)} />
    </Screen>
  )
}

function AccountSheet({ account, onClose }: { account: Account | null; onClose: () => void }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem, say, failed, clear } = useFormProblem()
  const [name, setName] = useState(account?.name ?? "")
  const [type, setType] = useState<AccountType>(account?.account_type ?? "card")
  const [balance, setBalance] = useState(account ? String(account.balance) : "")
  const [color, setColor] = useState<string>(account?.color ?? swatches[8])
  const dirty = useDirty([name, type, balance, color])
  const create = $api.useMutation("post", "/accounts")
  const update = $api.useMutation("patch", "/accounts/{id}")
  const remove = $api.useMutation("delete", "/accounts/{id}")

  const done = (message: string) => { invalidateMoney(); toast(message); onClose() }

  function save() {
    clear()
    if (!name.trim()) {
      say(t("errors.required"))
      return
    }
    const body = { account: { name: name.trim(), account_type: type, balance: Number(balance) || 0, color } }
    if (account) {
      update.mutate({ params: { path: { id: account.id } }, body }, { onSuccess: () => done(t("accounts.saved")), onError: failed })
    } else {
      create.mutate({ body: { account: { ...body.account, currency: "KZT" } } }, { onSuccess: () => done(t("accounts.created")), onError: failed })
    }
  }

  async function destroy() {
    clear()
    if (!account) return
    const yes = await confirm(t("common.delete"), t("accounts.deleteConfirm"), t("common.delete"), t("common.cancel"))
    if (!yes) return
    remove.mutate({ params: { path: { id: account.id } } }, { onSuccess: () => done(t("accounts.deleted")), onError: failed })
  }

  return (
    <Sheet
      visible
      onClose={onClose}
      title={account ? t("accounts.editAccount") : t("accounts.newAccount")}
      problem={problem}
      dirty={dirty}
      footer={
        <>
          <Button title={t("common.save")} onPress={save} loading={create.isPending || update.isPending} disabled={!name.trim()} />
          {account ? (
            <Button variant="ghost" icon="trash-2" title={t("common.delete")} onPress={destroy} loading={remove.isPending} />
          ) : null}
        </>
      }
    >
      <Field label={t("accounts.name")} value={name} onChangeText={setName} maxLength={50} autoFocus={!account} />
      <View style={styles.typeWrap}>
        <Text variant="small" tone="muted" weight="500">{t("accounts.type")}</Text>
        <View style={styles.types}>
          {TYPES.map((value) => (
            <TypeChip key={value} type={value} on={type === value} onPress={() => setType(value)} label={t(`accounts.types.${value}`)} />
          ))}
        </View>
      </View>
      <Field
        label={`${account ? t("accounts.balance") : t("accounts.initialBalance")}, ₸`}
        value={balance}
        onChangeText={(text) => setBalance(cleanAmount(text.startsWith("-") ? text.slice(1) : text))}
        keyboardType="decimal-pad"
        placeholder="0"
      />
      <ColorPicker label={t("accounts.color")} value={color} onChange={setColor} />
    </Sheet>
  )
}

function TypeChip({ type, on, onPress, label }: { type: AccountType; on: boolean; onPress: () => void; label: string }) {
  const colors = usePalette()
  const large = useLargeText()
  return (
    <Pressable
      accessibilityRole="radio"
      accessibilityState={{ checked: on }}
      onPress={onPress}
      style={[styles.typeChip, large && styles.typeChipLarge, { borderColor: on ? colors.accent : colors.line, backgroundColor: on ? colors.accentSoft : colors.surface }]}
    >
      <DataIcon icon={accountTypeIcon(type)} color={on ? colors.accent : colors.muted} size={28} />
      <Text variant="small" weight={on ? "600" : "500"}>{label}</Text>
    </Pressable>
  )
}

const styles = StyleSheet.create({
  headerRight: { marginRight: space[2] },
  totalFoot: { flexDirection: "row", justifyContent: "space-between", alignItems: "center", marginTop: space[2] },
  list: { paddingVertical: space[2] },
  row: { flexDirection: "row", alignItems: "center", gap: space[3], paddingVertical: space[3], paddingHorizontal: space[4], minHeight: 56 },
  body: { flex: 1, minWidth: 0, flexDirection: "row", alignItems: "center", gap: space[3] },
  bodyStacked: { flexDirection: "column", alignItems: "stretch", gap: space[1] },
  totalFootStacked: { flexDirection: "column", alignItems: "flex-start", gap: space[2] },
  grow: { flex: 1, minWidth: 0 },
  typeWrap: { gap: space[2] },
  types: { flexDirection: "row", flexWrap: "wrap", gap: space[2] },
  typeChip: {
    flexGrow: 1, flexBasis: "45%", flexDirection: "row", alignItems: "center", gap: space[2],
    minHeight: 48, paddingHorizontal: space[3], borderRadius: 10, borderWidth: 1,
  },
  typeChipLarge: { flexBasis: "100%" },
})
