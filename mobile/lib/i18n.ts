import i18n from "i18next"
import { initReactI18next } from "react-i18next"

// Before i18next looks for it.
import "./plurals"

import en from "../locales/en.json"
import kk from "../locales/kk.json"
import ru from "../locales/ru.json"
import { initialLanguage, rememberLanguage, type AppLanguage } from "./language"

// ru, kk and en (STANDARDS §6), one JSON file each in locales/; CI checks they
// carry the same keys and that every key the code asks for exists
// (scripts/check-i18n.mjs).
i18n.use(initReactI18next).init({
  resources: { ru: { translation: ru }, kk: { translation: kk }, en: { translation: en } },
  lng: initialLanguage(),
  fallbackLng: "ru",
  interpolation: { escapeValue: false },
  returnNull: false,
})

export function changeLanguage(lng: AppLanguage) {
  rememberLanguage(lng)
  return i18n.changeLanguage(lng)
}

export default i18n
