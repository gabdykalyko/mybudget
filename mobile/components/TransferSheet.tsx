import { useState } from "react"
import { useTranslation } from "react-i18next"

import { $api, invalidateMoney, type Account } from "../lib/client"
import { formatMoney, today } from "../lib/format"
import { accountOptions } from "../lib/pickers"
import { Button } from "./Button"
import { DateField } from "./DateField"
import { Field, cleanAmount } from "./Field"
import { Select } from "./Select"
import { Sheet } from "./Sheet"
import { useToast } from "./Toast"
import { useFormProblem } from "./FormProblem"

/** Moving money between two of one's accounts: what web/'s transfer dialog
 *  checked before sending (both picked, different, a positive amount, no
 *  more than the first holds), the API checks again. */
export function transferProblem(
  from: Account | undefined, to: Account | undefined, amount: number,
): "selectAccount" | "sameAccountError" | "invalidAmount" | "insufficientFunds" | null {
  if (!from || !to) return "selectAccount"
  if (from.id === to.id) return "sameAccountError"
  if (!(amount > 0)) return "invalidAmount"
  if (amount > Number(from.balance)) return "insufficientFunds"
  return null
}

export function TransferSheet({ visible, onClose }: { visible: boolean; onClose: () => void }) {
  const { t } = useTranslation()
  const toast = useToast()
  const { problem: failure, say, failedWith, clear } = useFormProblem()
  const accounts = $api.useQuery("get", "/accounts")
  const create = $api.useMutation("post", "/transfers")
  const [fromId, setFromId] = useState<number | null>(null)
  const [toId, setToId] = useState<number | null>(null)
  const [amount, setAmount] = useState("")
  const [description, setDescription] = useState("")
  const [date, setDate] = useState(today())

  const list = accounts.data ?? []
  const from = list.find((a) => a.id === fromId)
  const to = list.find((a) => a.id === toId)

  // The sheet stays mounted: closing without sending empties it.
  function reset() {
    setFromId(null)
    setToId(null)
    setAmount("")
    setDescription("")
    setDate(today())
    clear()
  }

  function submit() {
    clear()
    const problem = transferProblem(from, to, Number(amount))
    if (problem) {
      say(t(`transfer.${problem}`))
      return
    }
    create.mutate(
      {
        body: {
          transfer: {
            from_account_id: from!.id,
            to_account_id: to!.id,
            amount: Number(amount),
            currency: "KZT",
            description: description.trim() || null,
            transfer_date: date,
          },
        },
      },
      {
        onSuccess: () => {
          invalidateMoney()
          toast(t("transfer.success"))
          reset()
          onClose()
        },
        onError: (error) => failedWith(error, t("transfer.error")),
      },
    )
  }

  return (
    <Sheet
      visible={visible}
      onClose={() => { reset(); onClose() }}
      dirty={fromId !== null || toId !== null || amount !== "" || description !== ""}
      title={t("transfer.title")}
      problem={failure}
      footer={<Button icon="repeat" title={t("transfer.submit")} onPress={submit} loading={create.isPending} />}
    >
      <Select
        label={t("transfer.fromAccount")}
        value={fromId}
        options={accountOptions(list)}
        onChange={setFromId}
        placeholder={t("transfer.selectAccount")}
      />
      <Select
        label={t("transfer.toAccount")}
        value={toId}
        options={accountOptions(list.filter((a) => a.id !== fromId))}
        onChange={setToId}
        placeholder={t("transfer.selectAccount")}
      />
      <Field
        big
        label={`${t("transfer.amount")}, ₸`}
        hint={from ? `${t("transfer.available")}: ${formatMoney(Number(from.balance))}` : undefined}
        value={amount}
        onChangeText={(text) => setAmount(cleanAmount(text))}
        keyboardType="decimal-pad"
        placeholder="0"
      />
      <Field
        label={t("transfer.description")}
        placeholder={t("transfer.descriptionPlaceholder")}
        value={description}
        onChangeText={setDescription}
        maxLength={255}
      />
      <DateField label={t("transfer.date")} value={date} onChange={setDate} />
    </Sheet>
  )
}
