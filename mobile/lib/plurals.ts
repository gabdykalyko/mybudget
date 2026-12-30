// Hermes has no Intl.PluralRules, and without it i18next takes "_other" for
// every number ("Осталось 90 дня"). This is the part of it i18next uses, for
// the app's three languages, with CLDR's cardinal rules (the site's are in
// api/config/locales/plurals.rb). Where the engine has its own, it stays.
type Category = "one" | "few" | "many" | "other"

const RULES: Record<string, { categories: Category[]; select: (n: number) => Category }> = {
  ru: {
    categories: ["one", "few", "many", "other"],
    select: (n) => {
      if (!Number.isInteger(n)) return "other"
      const ten = n % 10
      const hundred = n % 100
      if (ten === 1 && hundred !== 11) return "one"
      if (ten >= 2 && ten <= 4 && (hundred < 12 || hundred > 14)) return "few"
      return "many"
    },
  },
  kk: { categories: ["one", "other"], select: (n) => (n === 1 ? "one" : "other") },
  en: { categories: ["one", "other"], select: (n) => (n === 1 ? "one" : "other") },
}

export class CardinalRules {
  private rule: (typeof RULES)[string]

  constructor(locale?: string) {
    this.rule = RULES[String(locale ?? "en").slice(0, 2)] ?? RULES.en
  }

  select(n: number): Category {
    return this.rule.select(Math.abs(n))
  }

  resolvedOptions() {
    return { pluralCategories: this.rule.categories }
  }
}

export function installPluralRules(target: { PluralRules?: unknown } = Intl) {
  if (!target.PluralRules) target.PluralRules = CardinalRules
}

installPluralRules()
