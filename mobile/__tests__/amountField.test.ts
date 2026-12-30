import { cleanAmount, showAmount } from "../components/Field"

it("keeps a comma a person typed on a Russian or Kazakh phone", () => {
  for (const language of ["ru", "kk"]) {
    expect(showAmount(cleanAmount("1500,"), language)).toBe("1500,")
    expect(showAmount(cleanAmount("1500,5"), language)).toBe("1500,5")
    // What is shown, typed on: still the same amount.
    expect(cleanAmount(showAmount("1500.5", language) + "5")).toBe("1500.55")
  }
})

it("keeps the point in English", () => {
  expect(showAmount(cleanAmount("1500.5"), "en")).toBe("1500.5")
})
