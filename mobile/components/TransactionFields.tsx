import { View, StyleSheet } from "react-native"
import { useTranslation } from "react-i18next"

import { $api, type Kind, type Transaction } from "../lib/client"
import { failureText } from "../lib/failure"
import { today } from "../lib/format"
import { accountOptions, categoryOptions } from "../lib/pickers"
import { space } from "../lib/theme"
import { DateField } from "./DateField"
import { Field, cleanAmount } from "./Field"
import { Segmented } from "./Segmented"
import { Select } from "./Select"

/** The picker's "no account" line; no account has this id. */
const NO_ACCOUNT = 0

/** An operation as it is being typed: text in the fields, ids from pickers. */
export interface TransactionDraft {
  type: Kind
  amount: string
  categoryId: number | null
  /** `undefined`: not chosen yet, a new operation takes the default one;
   *  `null`: no account, chosen. */
  accountId: number | null | undefined
  date: string
  description: string
  cashback: string
}

export function emptyDraft(type: Kind = "expense"): TransactionDraft {
  return { type, amount: "", categoryId: null, accountId: undefined, date: today(), description: "", cashback: "" }
}

export function draftOf(item: Transaction): TransactionDraft {
  return {
    type: item.transaction_type,
    amount: String(item.amount),
    categoryId: item.category?.id ?? null,
    accountId: item.account?.id ?? null,
    date: item.transaction_date,
    description: item.description ?? "",
    cashback: item.cashback_amount ? String(item.cashback_amount) : "",
  }
}

/** Whether a new operation has anything in it that a person put there. The
 *  type and the account come chosen already. */
export function hasInput(draft: TransactionDraft): boolean {
  return draft.amount !== "" || draft.categoryId !== null || draft.description !== ""
    || draft.cashback !== "" || draft.date !== today()
}

/** What the form can send: a positive amount and a category, as web/ asked. */
export function isComplete(draft: TransactionDraft): boolean {
  const missing = missingFields(draft)
  return !missing.amount && !missing.category
}

/** Which of the two required fields still keeps the form from being sent. */
export function missingFields(draft: TransactionDraft) {
  return { amount: !(Number(draft.amount) > 0), category: draft.categoryId === null }
}

/** The API's body for a draft. Cashback belongs to expenses only; an
 *  emptied cashback field clears it. */
export function bodyOf(draft: TransactionDraft, { withType }: { withType: boolean }) {
  return {
    ...(withType ? { transaction_type: draft.type, currency: "KZT" as const } : {}),
    amount: Number(draft.amount),
    category_id: draft.categoryId ?? undefined,
    account_id: draft.accountId ?? null,
    transaction_date: draft.date,
    description: draft.description.trim() || null,
    cashback_amount: draft.type === "expense" && Number(draft.cashback) > 0 ? Number(draft.cashback) : null,
  }
}

/** The fields web/ had for a new operation (type, amount, category, account,
 *  date, description, cashback on an expense); editing hides the type. */
export function TransactionFields({
  draft, onChange, editing = false, showMissing = false,
}: {
  draft: TransactionDraft
  onChange: (draft: TransactionDraft) => void
  editing?: boolean
  /** After a press on "save": say under each required field what it lacks. */
  showMissing?: boolean
}) {
  const { t } = useTranslation()
  const categories = $api.useQuery("get", "/categories", { params: { query: { type: draft.type } } })
  const accounts = $api.useQuery("get", "/accounts")
  const missing = missingFields(draft)
  // With no connection and nothing read before, say why the list is empty.
  const unread = categories.isError && !categories.data
  const set = (patch: Partial<TransactionDraft>) => onChange({ ...draft, ...patch })

  return (
    <View style={styles.form}>
      {editing ? null : (
        <Segmented
          stretch
          value={draft.type}
          options={[
            { value: "expense", label: t("transactions.expense") },
            { value: "income", label: t("transactions.income") },
          ]}
          // Categories are per type: the one picked does not carry over.
          onChange={(type) => set({ type, categoryId: null })}
        />
      )}
      <Field
        big
        label={`${t("transactions.amount")}, ₸`}
        value={draft.amount}
        onChangeText={(text) => set({ amount: cleanAmount(text) })}
        keyboardType="decimal-pad"
        placeholder="0"
        autoFocus={!editing}
        error={showMissing && missing.amount ? t("errors.amount") : undefined}
      />
      <Select
        label={t("transactions.category")}
        value={draft.categoryId}
        options={categoryOptions(categories.data)}
        onChange={(categoryId) => set({ categoryId })}
        placeholder={t("transactions.selectCategory")}
        error={unread
          ? failureText(categories.error, t("errors.offline"), t("errors.generic"))
          : showMissing && missing.category ? t("transactions.selectCategory") : undefined}
      />
      {editing ? null : (
        <Select
          label={t("transactions.account")}
          value={draft.accountId === null ? NO_ACCOUNT : draft.accountId}
          options={[...accountOptions(accounts.data), { value: NO_ACCOUNT, label: t("transactions.noAccount") }]}
          onChange={(accountId) => set({ accountId: accountId === NO_ACCOUNT ? null : accountId })}
          placeholder={t("transactions.noAccount")}
        />
      )}
      <DateField label={t("transactions.date")} value={draft.date} onChange={(date) => set({ date })} />
      <Field
        label={t("transactions.description")}
        value={draft.description}
        onChangeText={(description) => set({ description })}
        maxLength={255}
      />
      {draft.type === "expense" ? (
        <Field
          label={`${t("transactions.cashback")}, ₸`}
          value={draft.cashback}
          onChangeText={(text) => set({ cashback: cleanAmount(text) })}
          keyboardType="decimal-pad"
          placeholder="0"
        />
      ) : null}
    </View>
  )
}

const styles = StyleSheet.create({
  form: { gap: space[4] },
})
