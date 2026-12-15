import MaterialCommunityIcons from "@expo/vector-icons/MaterialCommunityIcons"
import type { ComponentProps } from "react"
import { View } from "react-native"

import { tint, usePalette } from "../lib/theme"

type IconName = ComponentProps<typeof MaterialCommunityIcons>["name"]

// The API stores the icon names web/ used (lucide's); these are the same
// pictures in the icon set the app ships. An unknown name is a plain circle.
const ICONS: Record<string, IconName> = {
  utensils: "silverware-fork-knife",
  "shopping-cart": "cart-outline",
  car: "car-outline",
  home: "home-outline",
  smartphone: "cellphone",
  "gamepad-2": "gamepad-variant-outline",
  shirt: "tshirt-crew-outline",
  "heart-pulse": "heart-pulse",
  "graduation-cap": "school-outline",
  bike: "bike",
  laptop: "laptop",
  plane: "airplane",
  gift: "gift-outline",
  banknote: "cash",
  "trending-up": "trending-up",
  "rotate-ccw": "cash-refund",
  circle: "circle-outline",
  wallet: "wallet-outline",
  "credit-card": "credit-card-outline",
  "piggy-bank": "piggy-bank-outline",
  target: "target",
}

/** The icons a person can pick for a category (the list web/ offered). */
export const CATEGORY_ICONS = [
  "utensils", "shopping-cart", "car", "home", "smartphone", "gamepad-2", "shirt", "heart-pulse",
  "graduation-cap", "bike", "laptop", "plane", "gift", "banknote", "trending-up", "circle",
] as const

/** The icons a person can pick for a goal (the site's list, FormsHelper::GOAL_ICONS). */
export const GOAL_ICONS = [
  "target", "piggy-bank", "plane", "home", "car", "laptop", "smartphone", "graduation-cap",
  "gift", "heart-pulse", "bike", "shirt", "gamepad-2", "banknote", "trending-up", "circle",
] as const

const ACCOUNT_TYPE_ICONS: Record<string, IconName> = {
  cash: "wallet-outline",
  card: "credit-card-outline",
  savings: "piggy-bank-outline",
  investment: "chart-line",
}

export function iconFor(name: string | null | undefined): IconName {
  return (name && ICONS[name]) || "circle-outline"
}

export function accountTypeIcon(type: string): IconName {
  return ACCOUNT_TYPE_ICONS[type] ?? "wallet-outline"
}

/** A category's or an account's icon in a tinted circle of its colour. */
export function DataIcon({
  name, icon, color, size = 40,
}: { name?: string | null; icon?: IconName; color?: string | null; size?: number }) {
  const colors = usePalette()
  const hue = color || colors.muted
  return (
    <View
      // A picture of what the row already says in words: not read aloud.
      aria-hidden
      importantForAccessibility="no-hide-descendants"
      style={{
        width: size, height: size, borderRadius: size / 2, backgroundColor: tint(hue, 0.16),
        alignItems: "center", justifyContent: "center",
      }}
    >
      <MaterialCommunityIcons name={icon ?? iconFor(name)} size={Math.round(size * 0.5)} color={hue} />
    </View>
  )
}
