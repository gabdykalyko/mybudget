import { emptyDraft, isComplete, missingFields } from "../components/TransactionFields"

jest.mock("../lib/client", () => ({}))

it("names what still keeps a new operation from being saved", () => {
  expect(missingFields(emptyDraft())).toEqual({ amount: true, category: true })
  expect(missingFields({ ...emptyDraft(), amount: "10" })).toEqual({ amount: false, category: true })
  expect(isComplete({ ...emptyDraft(), amount: "10", categoryId: 1 })).toBe(true)
  expect(missingFields({ ...emptyDraft(), amount: "0" }).amount).toBe(true)
})
