// Generated from design/tokens.json by scripts/build-tokens.mjs — do not edit.
export const palette = {
  "light": {
    "bg": "#FAFAFA",
    "surface": "#FFFFFF",
    "surface2": "#F5F5F5",
    "line": "#E5E5E5",
    "text": "#0A0A0A",
    "muted": "#737373",
    "primary": "#171717",
    "primaryInk": "#FAFAFA",
    "accent": "#4F46E5",
    "accentInk": "#FFFFFF",
    "accentSoft": "#EEF2FF",
    "income": "#16A34A",
    "incomeSoft": "#DCFCE7",
    "expense": "#DC2626",
    "expenseSoft": "#FEE2E2",
    "savings": "#2563EB",
    "savingsSoft": "#DBEAFE",
    "warning": "#CA8A04",
    "warningSoft": "#FEF9C3",
    "telegram": "#2AABEE",
    "telegramInk": "#FFFFFF",
    "overlay": "#0A0A0A80",
    "tabbar": "#FFFFFF"
  },
  "dark": {
    "bg": "#0A0A0A",
    "surface": "#171717",
    "surface2": "#262626",
    "line": "#2E2E2E",
    "text": "#FAFAFA",
    "muted": "#A3A3A3",
    "primary": "#E5E5E5",
    "primaryInk": "#171717",
    "accent": "#818CF8",
    "accentInk": "#0A0A0A",
    "accentSoft": "#1E1B4B",
    "income": "#4ADE80",
    "incomeSoft": "#052E16",
    "expense": "#F87171",
    "expenseSoft": "#450A0A",
    "savings": "#60A5FA",
    "savingsSoft": "#172554",
    "warning": "#FACC15",
    "warningSoft": "#422006",
    "telegram": "#2AABEE",
    "telegramInk": "#FFFFFF",
    "overlay": "#000000B3",
    "tabbar": "#171717"
  }
} as const

export type Palette = { [K in keyof typeof palette.light]: string }

/** The colours a person picks for a category or an account (stored as hex). */
export const swatches = [
  "#ef4444",
  "#f97316",
  "#eab308",
  "#84cc16",
  "#22c55e",
  "#14b8a6",
  "#06b6d4",
  "#0ea5e9",
  "#6366f1",
  "#8b5cf6",
  "#a855f7",
  "#d946ef",
  "#ec4899",
  "#6b7280"
] as const

export const radius = {
  "sm": 6,
  "md": 10,
  "lg": 14,
  "xl": 20,
  "pill": 999
} as const

export const space = {
  "1": 4,
  "2": 8,
  "3": 12,
  "4": 16,
  "5": 20,
  "6": 24,
  "8": 32
} as const

export const typeScale = {
  "display": 30,
  "h1": 24,
  "h2": 18,
  "body": 15,
  "small": 13,
  "caption": 11
} as const
