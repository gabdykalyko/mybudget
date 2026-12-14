/// <reference types="jest" />
import { transferProblem } from "../components/TransferSheet"
import type { Account } from "../lib/client"

jest.mock("expo-secure-store", () => ({ getItem: () => null, getItemAsync: async () => null, setItemAsync: async () => {}, deleteItemAsync: async () => {} }))
jest.mock("expo-localization", () => ({ getLocales: () => [{ languageCode: "ru" }] }))

const account = (id: number, balance: number): Account =>
  ({ id, name: `A${id}`, account_type: "card", currency: "KZT", color: "#6366f1", icon: "wallet", balance })

describe("transferProblem", () => {
  const card = account(1, 5000)
  const cash = account(2, 0)

  it("asks for both accounts", () => {
    expect(transferProblem(undefined, cash, 10)).toBe("selectAccount")
    expect(transferProblem(card, undefined, 10)).toBe("selectAccount")
  })

  it("refuses the same account, a zero amount and more than there is", () => {
    expect(transferProblem(card, card, 10)).toBe("sameAccountError")
    expect(transferProblem(card, cash, 0)).toBe("invalidAmount")
    expect(transferProblem(card, cash, NaN)).toBe("invalidAmount")
    expect(transferProblem(card, cash, 5000.01)).toBe("insufficientFunds")
  })

  it("lets the whole balance move", () => {
    expect(transferProblem(card, cash, 5000)).toBeNull()
  })
})
