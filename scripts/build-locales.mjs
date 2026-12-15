#!/usr/bin/env node
// The app's texts (mobile/locales/{ru,kk,en}.json, i18next) are the one
// source for every text the site and the app share (STANDARDS §8: a text on
// both is called by the same key). This writes them out for Rails as
// api/config/locales/app.{ru,kk,en}.yml under `app:`, so the site says
// t("app.dashboard.totalBalance") where the app says t("dashboard.totalBalance"):
//   - {{name}} becomes %{name};
//   - plural keys (count_one, count_few...) become a hash Rails pluralizes
//     (config/locales/plurals.rb has the rules for ru and kk).
// The Docker build copies api/ on its own, so the outputs are committed; CI
// runs `--check` to fail when one is out of date. Texts only the site has are
// in api/config/locales/site.*.yml.
//
//   node scripts/build-locales.mjs [--check]
import fs from "node:fs"
import path from "node:path"
import { fileURLToPath } from "node:url"

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..")
const check = process.argv.includes("--check")
const PLURAL = /^(.+)_(zero|one|two|few|many|other)$/

function convert(value) {
  if (Array.isArray(value)) return value.map(convert)
  if (value && typeof value === "object") {
    const out = {}
    for (const [key, inner] of Object.entries(value)) {
      const plural = key.match(PLURAL)
      if (plural && typeof inner === "string") {
        out[plural[1]] ??= {}
        out[plural[1]][plural[2]] = convert(inner)
      } else {
        out[key] = convert(inner)
      }
    }
    return out
  }
  return String(value).replace(/\{\{\s*(\w+)\s*\}\}/g, "%{$1}")
}

// YAML by hand: every string double-quoted (JSON's escaping is valid YAML),
// so no word like "no" or "on" turns into a boolean.
function yaml(value, indent) {
  const pad = "  ".repeat(indent)
  if (Array.isArray(value)) return value.map((v) => `\n${pad}- ${JSON.stringify(v)}`).join("")
  return Object.entries(value).map(([k, v]) => {
    const key = /^[A-Za-z_][\w-]*$/.test(k) ? k : JSON.stringify(k)
    return typeof v === "string" ? `\n${pad}${key}: ${JSON.stringify(v)}` : `\n${pad}${key}:${yaml(v, indent + 1)}`
  }).join("")
}

let stale = false
for (const lang of ["ru", "kk", "en"]) {
  const source = JSON.parse(fs.readFileSync(path.join(root, `mobile/locales/${lang}.json`), "utf8"))
  const text = `# Generated from mobile/locales/${lang}.json by scripts/build-locales.mjs — do not edit.\n` +
    `${lang}:\n  app:${yaml(convert(source), 2)}\n`
  const file = path.join(root, `api/config/locales/app.${lang}.yml`)
  if (check) {
    const current = fs.existsSync(file) ? fs.readFileSync(file, "utf8") : ""
    if (current !== text) {
      console.error(`${path.relative(root, file)} is out of date: run node scripts/build-locales.mjs`)
      stale = true
    }
  } else {
    fs.writeFileSync(file, text)
  }
}
if (stale) process.exit(1)
