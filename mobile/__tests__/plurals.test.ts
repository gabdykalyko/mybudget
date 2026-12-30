import { CardinalRules, installPluralRules } from "../lib/plurals"

// As on an iPhone: the engine has Intl but no PluralRules.
const own = Intl.PluralRules
beforeAll(() => { delete (Intl as { PluralRules?: unknown }).PluralRules })
afterAll(() => { (Intl as { PluralRules?: unknown }).PluralRules = own })

describe("word forms without the engine's Intl.PluralRules", () => {
  it("gives Russian and Kazakh the right form for 1, 2, 5, 21 and 90", () => {
    jest.isolateModules(() => {
      const i18n = require("../lib/i18n").default
      const t = (lng: string, key: string) => [1, 2, 5, 21, 90].map((count) => i18n.t(key, { count, lng }))

      expect(t("ru", "goals.daysLeft")).toEqual(
        ["Остался 1 день", "Осталось 2 дня", "Осталось 5 дней", "Остался 21 день", "Осталось 90 дней"])
      expect(t("ru", "accounts.accountsCount")).toEqual(["1 счёт", "2 счёта", "5 счетов", "21 счёт", "90 счетов"])
      expect(t("ru", "categories.subcategoriesCount")).toEqual(
        ["1 подкатегория", "2 подкатегории", "5 подкатегорий", "21 подкатегория", "90 подкатегорий"])
      expect(t("kk", "goals.daysLeft")).toEqual(["1 күн қалды", "2 күн қалды", "5 күн қалды", "21 күн қалды", "90 күн қалды"])
      expect(t("kk", "accounts.accountsCount")).toEqual(["1 шот", "2 шот", "5 шот", "21 шот", "90 шот"])
    })
  })

  it("agrees with CLDR (the engine running the tests) up to 1000", () => {
    for (const lng of ["ru", "kk", "en"]) {
      const real = new own(lng)
      const ours = new CardinalRules(lng)
      for (let n = 0; n <= 1000; n++) expect([lng, n, ours.select(n)]).toEqual([lng, n, real.select(n)])
    }
  })

  it("leaves an engine's own rules alone", () => {
    const target = { PluralRules: own }
    installPluralRules(target)
    expect(target.PluralRules).toBe(own)
  })
})
