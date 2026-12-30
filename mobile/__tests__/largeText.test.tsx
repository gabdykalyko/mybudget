import { render, screen } from "@testing-library/react-native"
import { StyleSheet } from "react-native"

import { Segmented } from "../components/Segmented"
import { TransactionRow } from "../components/TransactionRow"
import type { Transaction } from "../lib/client"

jest.mock("../lib/client", () => ({}))
jest.mock("react-native/Libraries/Utilities/useWindowDimensions", () => ({ __esModule: true, default: jest.fn() }))
const dimensions = jest.requireMock("react-native/Libraries/Utilities/useWindowDimensions").default as jest.Mock

function textSize(fontScale: number) {
  dimensions.mockReturnValue({ width: 390, height: 844, scale: 3, fontScale })
}

const options = [{ value: "a", label: "Расходы" }, { value: "b", label: "Доходы" }]
const row = {
  id: 1, transaction_type: "expense", amount: "100", description: "Выдуманная покупка с длинным названием",
  transaction_date: "2026-12-01", category: { name: "Категория", icon: "tag", color: "#000000" }, account: null,
} as unknown as Transaction

it("puts the choices one under another at the large text sizes", async () => {
  textSize(3.1)
  await render(<Segmented value="a" options={options} onChange={() => {}} />)
  expect(StyleSheet.flatten(screen.root!.props.style).flexDirection).toBe("column")
})

it("keeps them side by side at the usual size", async () => {
  textSize(1)
  await render(<Segmented value="a" options={options} onChange={() => {}} />)
  expect(StyleSheet.flatten(screen.root!.props.style).flexDirection).toBe("row")
})

it("wraps an operation's words instead of cutting them at the large sizes", async () => {
  textSize(3.1)
  await render(<TransactionRow item={row} />)
  expect(screen.getByText("Категория").props.numberOfLines).toBeUndefined()
  expect(screen.getByText(/Выдуманная покупка/).props.numberOfLines).toBeUndefined()
})
